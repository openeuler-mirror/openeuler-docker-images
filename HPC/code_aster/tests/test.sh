#!/bin/bash

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

# ---------------------------------------------------------------------------
# Code_Aster is shipped here as a *source* image, not a preinstalled solver:
#
#   - the Dockerfile clones https://github.com/ralic/Code_Aster.git under
#     /workspace/Code_Aster and checks out a fixed commit (ARG VERSION);
#   - it then builds a private Python 2.7.18 into /opt/python27, installs numpy
#     into it, symlinks it as `python`/`python2`, and finally runs
#     `./waf configure ... && ./waf build install -p || true` (build failures
#     are tolerated, so no `as_run`/`aster` executable is guaranteed).
#
# Code_Aster publishes no release tag for this snapshot mirror: the version its
# build system would report is fabricated at configure time by the fake `hg`
# shim the Dockerfile installs at /usr/local/bin/hg.  EXPECTED_VERSION is
# therefore the *git commit id* of the checkout (the image version directory is
# the short commit hash), not a semantic Code_Aster version.  The checked-out
# commit is the authoritative identity of the software in this image, so the
# version test asserts the source HEAD against EXPECTED_VERSION.
# ---------------------------------------------------------------------------

ASTER_SRC="/workspace/Code_Aster"

# Code_Aster 13.x runs on Python 2.7.  The Dockerfile installs Python 2.7.18
# into /opt/python27 and symlinks it as `python2` in /usr/local/bin.
PYTHON2=""
if command -v python2 >/dev/null 2>&1; then
    PYTHON2="python2"
elif [ -x /opt/python27/bin/python2.7 ]; then
    PYTHON2="/opt/python27/bin/python2.7"
fi

test_version() {
    local rev

    if ! command -v git >/dev/null 2>&1; then
        echo "FAIL: git is not installed in the image"
        return 1
    fi

    rev="$(git -C "${ASTER_SRC}" rev-parse --short="${#EXPECTED_VERSION}" HEAD 2>/dev/null || true)"
    if [ -z "${rev}" ]; then
        echo "FAIL: could not read git HEAD from ${ASTER_SRC}"
        return 1
    fi
    if [ "${rev}" = "${EXPECTED_VERSION}" ]; then
        echo "PASS: code_aster source checkout HEAD is ${rev}"
        return 0
    fi
    echo "FAIL: expected source commit ${EXPECTED_VERSION}, got ${rev}"
    return 1
}

test_source_tree() {
    local f missing=""

    for f in wscript waf waf.engine code_aster bibfor bibc bibpyt data; do
        [ -e "${ASTER_SRC}/${f}" ] || missing="${missing} ${f}"
    done
    if [ -n "${missing}" ]; then
        echo "FAIL: code_aster source tree incomplete, missing:${missing}"
        return 1
    fi
    if ! grep -q "Build script for Code_Aster" "${ASTER_SRC}/wscript" 2>/dev/null; then
        echo "FAIL: ${ASTER_SRC}/wscript is not the Code_Aster build script"
        return 1
    fi
    if [ ! -f "${ASTER_SRC}/code_aster/aster_version.pytmpl" ]; then
        echo "FAIL: code_aster version module template is missing"
        return 1
    fi

    echo "PASS: code_aster source tree present at ${ASTER_SRC}"
    return 0
}

test_python27() {
    local out

    if [ -z "${PYTHON2}" ]; then
        echo "FAIL: python2 interpreter not found"
        return 1
    fi

    out="$("${PYTHON2}" --version 2>&1 || true)"
    if [ "${out}" = "Python 2.7.18" ]; then
        echo "PASS: python2 runtime is ${out}"
        return 0
    fi
    echo "FAIL: expected python2 'Python 2.7.18', got '${out}'"
    return 1
}

test_numpy() {
    local out rc

    if [ -z "${PYTHON2}" ]; then
        echo "FAIL: python2 interpreter not found"
        return 1
    fi

    # Solve a 2x2 linear system through numpy.linalg.solve, which exercises the
    # numerical stack (LAPACK/BLAS) that Code_Aster's Python layer is built on.
    # 3*x0 + x1 = 9, x0 + 2*x1 = 8  ->  x = (2, 3).
    if out="$("${PYTHON2}" -c 'import numpy as np; a = np.array([[3.0, 1.0], [1.0, 2.0]]); b = np.array([9.0, 8.0]); x = np.linalg.solve(a, b); print("%.6f %.6f" % (x[0], x[1]))' 2>&1)"; then
        rc=0
    else
        rc=$?
    fi
    if [ "${rc}" -ne 0 ]; then
        echo "FAIL: numpy solve exited ${rc}"
        return 1
    fi
    if [ "${out}" = "2.000000 3.000000" ]; then
        echo "PASS: numpy linear solver returns correct solution (2.0, 3.0)"
        return 0
    fi
    echo "FAIL: unexpected numpy solve output: ${out}"
    return 1
}

main() {
    local failures=0

    test_version || failures=$((failures + 1))
    test_source_tree || failures=$((failures + 1))
    test_python27 || failures=$((failures + 1))
    test_numpy || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi
    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"