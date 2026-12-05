#!/bin/bash
# KunpengTest: version-evidence=upstream

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

# Palabos' compiled examples do not expose a --version option (cavity2d calls
# plbInit and then runs the fixed benchmark).  The image clones the upstream
# tag selected by its Dockerfile ARG and keeps the .git directory, so this
# script verifies only the immutable commit consistency between HEAD and
# refs/tags/v${EXPECTED_VERSION}.
# It deliberately does not treat that tag or a Dockerfile label as an
# independent semantic version; the pipeline maps the tag/commit to upstream
# evidence.
PALABOS_SRC="/opt/palabos"
CAVITY_BIN="${PALABOS_SRC}/examples/showCases/cavity2d/cavity2d"
MAX_WAIT_SECONDS=600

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

test_source_commit() {
    local tag head_sha tag_sha

    tag="v${EXPECTED_VERSION}"

    if [ ! -d "${PALABOS_SRC}/.git" ]; then
        echo "FAIL: upstream source checkout with .git is missing at ${PALABOS_SRC}"
        return 1
    fi
    if ! command -v git >/dev/null 2>&1; then
        echo "FAIL: git is not available to inspect the upstream checkout"
        return 1
    fi

    head_sha="$(git -C "${PALABOS_SRC}" rev-parse --verify 'HEAD^{commit}' 2>/dev/null || true)"
    tag_sha="$(git -C "${PALABOS_SRC}" rev-parse --verify "refs/tags/${tag}^{commit}" 2>/dev/null || true)"

    if [ -z "${head_sha}" ] || [ -z "${tag_sha}" ]; then
        echo "FAIL: cannot resolve HEAD or upstream tag ${tag} in ${PALABOS_SRC}"
        return 1
    fi
    if [ "${head_sha}" != "${tag_sha}" ]; then
        echo "FAIL: source HEAD ${head_sha} does not match commit ${tag_sha} of upstream tag ${tag}"
        return 1
    fi

    echo "PASS: source HEAD matches immutable commit ${head_sha} of upstream tag ${tag}"
    return 0
}

test_cavity2d_simulation() {
    local out err rc count

    if [ ! -x "${CAVITY_BIN}" ]; then
        echo "FAIL: cavity2d executable is missing at ${CAVITY_BIN}"
        return 1
    fi

    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/palabos-test.XXXXXX")" || {
        echo "FAIL: unable to create temporary working directory"
        return 1
    }
    mkdir -p "${WORKDIR}/tmp" || {
        echo "FAIL: unable to create output directory in ${WORKDIR}"
        return 1
    }

    out="${WORKDIR}/cavity2d.stdout"
    err="${WORKDIR}/cavity2d.stderr"

    # OpenMPI rejects execution as root unless explicitly allowed.  The test
    # does not depend on how the container is launched.
    export OMPI_ALLOW_RUN_AS_ROOT="${OMPI_ALLOW_RUN_AS_ROOT:-1}"
    export OMPI_ALLOW_RUN_AS_ROOT_CONFIRM="${OMPI_ALLOW_RUN_AS_ROOT_CONFIRM:-1}"

    ( cd "${WORKDIR}" && exec "${CAVITY_BIN}" ) >"${out}" 2>"${err}" &
    RUN_PID=$!

    # cavity2d has no iteration-count command-line option; bound the benchmark
    # with polling instead of depending on the external `timeout` tool.
    count=0
    while kill -0 "${RUN_PID}" 2>/dev/null; do
        if [ "${count}" -ge "${MAX_WAIT_SECONDS}" ]; then
            kill "${RUN_PID}" 2>/dev/null
            wait "${RUN_PID}" 2>/dev/null
            RUN_PID=""
            echo "FAIL: cavity2d did not complete within ${MAX_WAIT_SECONDS}s"
            return 1
        fi
        sleep 1
        count=$((count + 1))
    done

    wait "${RUN_PID}"
    rc=$?
    RUN_PID=""

    if [ "${rc}" -ne 0 ]; then
        echo "FAIL: cavity2d exited with status ${rc}"
        return 1
    fi

    if ! grep -qE '^step 0; t=0; av energy=' "${out}"; then
        echo "FAIL: cavity2d did not print its initial simulation step"
        return 1
    fi
    if ! grep -qE '^step 128000; t=10; av energy=' "${out}"; then
        echo "FAIL: cavity2d did not reach logged step 128000 (t=10)"
        return 1
    fi

    if [ ! -s "${WORKDIR}/tmp/plbLog.dat" ]; then
        echo "FAIL: cavity2d did not write tmp/plbLog.dat"
        return 1
    fi
    if ! grep -qx '2D cavity' "${WORKDIR}/tmp/plbLog.dat"; then
        echo "FAIL: tmp/plbLog.dat does not contain the cavity2d title"
        return 1
    fi
    if ! grep -qE '^Reynolds number:[[:space:]]+Re=100$' "${WORKDIR}/tmp/plbLog.dat"; then
        echo "FAIL: tmp/plbLog.dat does not report Reynolds number 100"
        return 1
    fi
    if ! grep -qE '^Lattice resolution:[[:space:]]+N=128$' "${WORKDIR}/tmp/plbLog.dat"; then
        echo "FAIL: tmp/plbLog.dat does not report lattice resolution N=128"
        return 1
    fi

    # cavity2d explicitly writes VTK files every t=1 through writeVTK(); these
    # are guaranteed by the program itself.  GIF output is intentionally not
    # asserted because the image does not install ImageMagick's `convert`.
    local vtk
    for vtk in vtk012800.vti vtk128000.vti; do
        if [ ! -s "${WORKDIR}/tmp/${vtk}" ]; then
            echo "FAIL: expected VTK output tmp/${vtk} is missing or empty"
            return 1
        fi
        if ! head -n 2 "${WORKDIR}/tmp/${vtk}" | grep -q '<VTKFile type="ImageData"'; then
            echo "FAIL: tmp/${vtk} does not have a VTK ImageData header"
            return 1
        fi
    done

    rm -rf "${WORKDIR}"
    WORKDIR=""

    echo "PASS: cavity2d completed t=10 benchmark with plbLog.dat and VTK output"
    return 0
}

main() {
    local failures=0

    test_source_commit || failures=$((failures + 1))
    test_cavity2d_simulation || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi

    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"
