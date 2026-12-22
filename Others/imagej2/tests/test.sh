#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

JAVA_BIN="java"
IMAGEJ_JAR="/opt/imagej2/imagej-all.jar"
WORKDIR="${TMPDIR:-/tmp}/imagej2-test-$$"

cleanup() {
    rm -rf "${WORKDIR}"
}
trap cleanup EXIT

mkdir -p "${WORKDIR}"

run_script() {
    local script_path="$1"
    local output rc

    if output="$("${JAVA_BIN}" \
        -Dimagej.updater.disableAutocheck=true \
        -jar "${IMAGEJ_JAR}" \
        --headless --run "${script_path}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: ImageJ2 script exited with status %s\n%s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    printf '%s\n' "${output}"
}

assert_output_line() {
    local output="$1"
    local expected_line="$2"
    local context="$3"

    if [[ $'\n'"${output}"$'\n' != *$'\n'"${expected_line}"$'\n'* ]]; then
        printf 'FAIL: %s: expected output line <%s> not found\n%s\n' \
            "${context}" "${expected_line}" "${output}" >&2
        return 1
    fi
}

test_runtime_assets() {
    if ! command -v "${JAVA_BIN}" >/dev/null 2>&1; then
        printf 'FAIL: java runtime not found in PATH\n' >&2
        return 1
    fi

    if [[ ! -r "${IMAGEJ_JAR}" ]]; then
        printf 'FAIL: ImageJ2 uber-jar not readable: %s\n' "${IMAGEJ_JAR}" >&2
        return 1
    fi

    printf 'PASS: java runtime and ImageJ2 uber-jar present\n'
}

test_version() {
    local script_path="${WORKDIR}/version.py"
    local output actual_version

    cat > "${script_path}" <<'PY'
#@ ImageJ ij
version = ij.app().getApp().getVersion()
print("IMAGEJ_VERSION=" + version.split("/")[0])
PY

    if ! output="$(run_script "${script_path}")"; then
        return 1
    fi

    actual_version="$(printf '%s\n' "${output}" | sed -n 's/^IMAGEJ_VERSION=//p' | head -n 1)"

    if [ "${actual_version}" != "${EXPECTED_VERSION}" ]; then
        printf 'FAIL: version: expected <%s>, got <%s>\n%s\n' \
            "${EXPECTED_VERSION}" "${actual_version}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact ImageJ2 version %s\n' "${actual_version}"
}

test_image_processing_and_io() {
    local script_path="${WORKDIR}/functional.py"
    local output_path="${WORKDIR}/imagej2-test-output.tif"
    local output

    cat > "${script_path}" <<PY
#@ ImageJ ij
#@ DatasetIOService dio
from jarray import array
from net.imagej.axis import AxisType, Axes
from net.imglib2.type.numeric.integer import UnsignedByteType

dims = array([4, 4], 'l')
axes = array([Axes.X, Axes.Y], AxisType)
ds = ij.dataset().create(dims, "imagej2-test", axes, 8, False, False)
img = ds.getImgPlus()
ij.op().image().fill(img, UnsignedByteType(42))
print("FILLED_MEAN=" + str(ij.op().stats().mean(img).getRealDouble()))
out = ij.dataset().create(dims, "imagej2-test-out", axes, 8, False, False)
ij.op().image().invert(out.getImgPlus(), img)
print("INVERTED_MEAN=" + str(ij.op().stats().mean(out.getImgPlus()).getRealDouble()))
path = "${output_path}"
dio.save(out, path)
reloaded = dio.open(path)
print("RELOADED_DIM=" + str(reloaded.dimension(0)) + "x" + str(reloaded.dimension(1)))
print("RELOADED_MEAN=" + str(ij.op().stats().mean(reloaded.getImgPlus()).getRealDouble()))
print("DONE_MARKER")
PY

    if ! output="$(run_script "${script_path}")"; then
        return 1
    fi

    if ! assert_output_line "${output}" "FILLED_MEAN=42.0" "fill"; then
        return 1
    fi
    if ! assert_output_line "${output}" "INVERTED_MEAN=213.0" "invert"; then
        return 1
    fi
    if ! assert_output_line "${output}" "RELOADED_DIM=4x4" "reloaded dimensions"; then
        return 1
    fi
    if ! assert_output_line "${output}" "RELOADED_MEAN=213.0" "reloaded mean"; then
        return 1
    fi
    if ! assert_output_line "${output}" "DONE_MARKER" "completion marker"; then
        return 1
    fi

    if [[ ! -s "${output_path}" ]]; then
        printf 'FAIL: saved TIFF missing or empty: %s\n' "${output_path}" >&2
        return 1
    fi

    printf 'PASS: image processing op and TIFF write/read data path\n'
}

main() {
    local failures=0

    if ! test_runtime_assets; then
        failures=$((failures + 1))
    fi
    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_image_processing_and_io; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
