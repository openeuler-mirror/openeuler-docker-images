#!/bin/bash
# KunpengTest: version-evidence=upstream
#
# Multiwfn is built from a specific upstream commit (cb37c53) and has no
# semantic version output. The banner only reports a hard-coded "Version
# 3.8(dev)" that does not map to the image tag. The image version is
# therefore verified by the pipeline against the upstream commit; this
# script performs functional assertions only.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

MULTIWFN_BIN="Multiwfn_noGUI"
BIN_PATH=""
WORKDIR=""

cleanup() {
    [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ] && rm -rf "${WORKDIR}"
}
trap cleanup EXIT

run_multiwfn() {
    ( cd "${WORKDIR}" && printf 'q\n' | "${BIN_PATH}" water.xyz 2>&1 )
}

test_banner() {
    local out
    out="$(run_multiwfn || true)"
    if printf '%s' "${out}" | grep -qF "Multiwfn -- A Multifunctional Wavefunction Analyzer"; then
        echo "PASS: Multiwfn banner printed"
        return 0
    fi
    echo "FAIL: banner not found in output: $(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-300)"
    return 1
}

test_load_xyz() {
    local out
    out="$(run_multiwfn || true)"
    if printf '%s' "${out}" | grep -qF "Loaded water.xyz successfully!"; then
        echo "PASS: loaded water.xyz successfully"
        return 0
    fi
    echo "FAIL: water.xyz was not loaded: $(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-300)"
    return 1
}

main() {
    local failures=0

    BIN_PATH="$(command -v "${MULTIWFN_BIN}" 2>/dev/null || true)"
    if [ -z "${BIN_PATH}" ]; then
        echo "FATAL: ${MULTIWFN_BIN} not found in PATH"
        return 1
    fi

    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/multiwfn-test.XXXXXX")"
    cat > "${WORKDIR}/water.xyz" <<'EOF'
3
water
O  0.000  0.000  0.000
H  0.757  0.586  0.000
H -0.757  0.586  0.000
EOF

    test_banner || failures=$((failures + 1))
    test_load_xyz || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi
    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"
