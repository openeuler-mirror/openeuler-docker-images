#!/bin/bash

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

# 3D Slicer is built from https://github.com/Slicer/Slicer at tag v${VERSION}
# and installed under /opt/Slicer-Release/Slicer-build (see the Dockerfile and
# build-Slicer.sh / the image README).  The launcher executable is ./Slicer.
SLICER_BIN="/opt/Slicer-Release/Slicer-build/Slicer"
SLICER_LIMIT_SECONDS=180

WORKDIR=""
RUN_PID=""

cleanup() {
    if [ -n "${RUN_PID}" ] && kill -0 "${RUN_PID}" 2>/dev/null; then
        kill "${RUN_PID}" 2>/dev/null
        wait "${RUN_PID}" 2>/dev/null
    fi
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

# Run Slicer headlessly in the writable temporary directory.  A polling loop
# bounds the run time without depending on the external `timeout` utility.
run_slicer() {
    local log="$1"
    shift
    local count=0

    ( cd "${WORKDIR}" && \
      export HOME="${WORKDIR}/home" && \
      export QT_QPA_PLATFORM=offscreen && \
      export QT_XCB_FORCE_SOFTWARE_OPENGL=1 && \
      export LIBGL_ALWAYS_SOFTWARE=1 && \
      exec "${SLICER_BIN}" "$@" ) >"${log}" 2>&1 &
    RUN_PID=$!

    while kill -0 "${RUN_PID}" 2>/dev/null; do
        if [ "${count}" -ge "${SLICER_LIMIT_SECONDS}" ]; then
            kill "${RUN_PID}" 2>/dev/null
            sleep 1
            kill -9 "${RUN_PID}" 2>/dev/null
            wait "${RUN_PID}" 2>/dev/null
            RUN_PID=""
            return 124
        fi
        sleep 1
        count=$((count + 1))
    done

    wait "${RUN_PID}"
    local rc=$?
    RUN_PID=""
    return "${rc}"
}

test_version() {
    local log="${WORKDIR}/version.log"
    local rc out line actual

    run_slicer "${log}" --version
    rc=$?
    if [ "${rc}" -eq 124 ]; then
        printf 'FAIL: %s --version exceeded %s seconds\n' "${SLICER_BIN}" "${SLICER_LIMIT_SECONDS}"
        return 1
    fi
    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: %s --version exited %s\n' "${SLICER_BIN}" "${rc}"
        tail -n 5 "${log}" 2>/dev/null
        return 1
    fi

    out="$(<"${log}")"
    line="$(printf '%s\n' "${out}" | grep -m1 '^Slicer ' || true)"
    if [ -z "${line}" ]; then
        printf 'FAIL: --version output did not contain a "Slicer <version>" line\n'
        return 1
    fi

    # qSlicerCoreApplication prints "<applicationName> <applicationVersion>".
    # Upstream CMake/SlicerVersion.cmake defines the version string as
    # <major>.<minor>.<patch> with an optional -<YYYY-MM-DD> build-date suffix
    # for non-Stable builds.  Parse that exact format and compare the semantic
    # version component exactly with EXPECTED_VERSION.
    if [[ ! "${line}" =~ ^Slicer\ ([0-9]+\.[0-9]+\.[0-9]+)(-[0-9]{4}-[0-9]{2}-[0-9]{2})?$ ]]; then
        printf 'FAIL: unexpected --version format: %s\n' "${line}"
        return 1
    fi
    actual="${BASH_REMATCH[1]}"
    if [ "${actual}" != "${EXPECTED_VERSION}" ]; then
        printf 'FAIL: version mismatch: expected %s, got %s\n' "${EXPECTED_VERSION}" "${actual}"
        return 1
    fi

    printf 'PASS: exact version %s from "%s"\n' "${actual}" "${line}"
    return 0
}

test_core_pipeline() {
    local script="${WORKDIR}/core_test.py"
    local result="${WORKDIR}/core.result"
    local log="${WORKDIR}/core.log"
    local rc status reason

    cat > "${script}" <<'PY_EOF'
import os
import sys

import numpy as np
import vtk
from vtk.util.numpy_support import numpy_to_vtk
import slicer

workdir = os.environ["SLICER_TEST_WORKDIR"]
result_path = os.path.join(workdir, "core.result")
nrrd_path = os.path.join(workdir, "roundtrip.nrrd")


def write_failure(message):
    with open(result_path, "w") as handle:
        handle.write("status=fail\n")
        handle.write("reason=%s\n" % str(message).replace("\n", " | "))


def require(condition, message):
    if not condition:
        raise RuntimeError(message)


def close_enough(a, b):
    return all(abs(float(x) - float(y)) <= 1e-4 * max(1.0, abs(float(y))) for x, y in zip(a, b))


try:
    dims = (4, 5, 6)
    origin = (10.0, 20.0, 30.0)
    spacing = (0.5, 0.75, 1.25)

    # Deterministic even-valued volume: avoids any ambiguity at the threshold.
    array = (np.arange(dims[0] * dims[1] * dims[2], dtype=np.int16) * 2).reshape(
        (dims[2], dims[1], dims[0])
    )

    image = vtk.vtkImageData()
    image.SetDimensions(*dims)
    image.SetOrigin(*origin)
    image.SetSpacing(*spacing)
    vtk_array = numpy_to_vtk(np.ascontiguousarray(array.ravel()), deep=True)
    vtk_array.SetName("Scalars")
    image.GetPointData().SetScalars(vtk_array)

    node = slicer.mrmlScene.AddNewNodeByClass("vtkMRMLScalarVolumeNode", "RoundTripInput")
    node.SetAndObserveImageData(image)
    node.SetOrigin(*origin)
    node.SetSpacing(*spacing)

    require(slicer.util.saveNode(node, nrrd_path), "slicer.util.saveNode failed: %s" % nrrd_path)
    require(os.path.isfile(nrrd_path) and os.path.getsize(nrrd_path) > 0,
            "saved NRRD file is missing or empty: %s" % nrrd_path)

    slicer.mrmlScene.Clear(0)
    loaded = slicer.util.loadVolume(nrrd_path, {"name": "RoundTripLoaded"})
    require(loaded is not None, "slicer.util.loadVolume returned no node")

    loaded_array = np.array(slicer.util.arrayFromVolume(loaded), copy=True)
    require(loaded_array.shape == array.shape,
            "loaded shape %r != expected %r" % (loaded_array.shape, array.shape))
    require(np.array_equal(loaded_array, array), "voxel data changed after NRRD round-trip")
    require(close_enough(loaded.GetSpacing(), spacing),
            "spacing %r != %r" % (loaded.GetSpacing(), spacing))
    require(close_enough(loaded.GetOrigin(), origin),
            "origin %r != %r" % (loaded.GetOrigin(), origin))

    # Exercise a built-in Slicer CLI module through the Python CLI pipeline.
    output_volume = slicer.mrmlScene.AddNewNodeByClass("vtkMRMLScalarVolumeNode", "ThresholdOutput")
    parameters = {
        "InputVolume": loaded.GetID(),
        "OutputVolume": output_volume.GetID(),
        "ThresholdType": "Above",
        "ThresholdValue": 51.0,
        "OutsideValue": -1.0,
    }
    cli_node = slicer.cli.runSync(
        slicer.modules.thresholdscalarvolume,
        None,
        parameters,
        update_display=False,
    )
    require(cli_node is not None, "slicer.cli.runSync returned no CLI parameter node")
    require(cli_node.GetStatusString() == "Completed",
            "ThresholdScalarVolume status=%s error=%s" %
            (cli_node.GetStatusString(), cli_node.GetErrorText()))
    require(output_volume.GetImageData() is not None,
            "ThresholdScalarVolume produced no output image data")

    thresholded = np.array(slicer.util.arrayFromVolume(output_volume), copy=True)
    expected = np.where(array > 51, np.int16(-1), array)
    require(thresholded.shape == expected.shape and np.array_equal(thresholded, expected),
            "threshold output mismatch; unique values=%r" % (np.unique(thresholded),))

    with open(result_path, "w") as handle:
        handle.write("status=pass\n")
        handle.write("voxels=%d\n" % array.size)
        handle.write("kept=%d\n" % int(np.count_nonzero(expected != -1)))
        handle.write("outside=%d\n" % int(np.count_nonzero(expected == -1)))
except Exception as exc:
    if not os.path.exists(result_path):
        write_failure(exc)
    raise
PY_EOF

    if [ ! -s "${script}" ]; then
        printf 'FAIL: could not write Slicer python test script\n'
        return 1
    fi

    export SLICER_TEST_WORKDIR="${WORKDIR}"
    run_slicer "${log}" \
        --no-main-window \
        --no-splash \
        --ignore-slicerrc \
        --exit-after-startup \
        --python-script "${script}"
    rc=$?
    unset SLICER_TEST_WORKDIR

    if [ "${rc}" -eq 124 ]; then
        printf 'FAIL: Slicer python pipeline exceeded %s seconds\n' "${SLICER_LIMIT_SECONDS}"
        return 1
    fi

    status=""
    reason=""
    if [ -f "${result}" ]; then
        status="$(sed -n 's/^status=//p' "${result}" | head -n 1)"
        reason="$(sed -n 's/^reason=//p' "${result}" | head -n 1)"
    fi

    if [ "${rc}" -ne 0 ] || [ "${status}" != "pass" ]; then
        printf 'FAIL: Slicer volume I/O and CLI threshold pipeline failed (rc=%s, status=%s): %s\n' \
            "${rc}" "${status:-missing}" "${reason:-no result detail}"
        tail -n 5 "${log}" 2>/dev/null
        return 1
    fi

    printf 'PASS: Slicer MRML NRRD save/load round-trip and ThresholdScalarVolume CLI filter verified\n'
    return 0
}

main() {
    local failures=0

    if [ ! -x "${SLICER_BIN}" ]; then
        printf 'FATAL: Slicer executable not found: %s\n' "${SLICER_BIN}"
        return 1
    fi

    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/3dslicer-test.XXXXXX")"
    if [ ! -d "${WORKDIR}" ]; then
        printf 'FATAL: could not create temporary work directory\n'
        return 1
    fi
    mkdir -p "${WORKDIR}/home"

    test_version || failures=$((failures + 1))
    test_core_pipeline || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"
