#!/bin/bash

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

ROOT_CONFIG="root-config"
ROOT_BIN="root"

WORKDIR=""

cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

# The image tag uses the hyphenated form (e.g. v6-42-00) while ROOT's own
# release/version string is dotted major.minor.patch (ROOT_VERSION in
# cmake/modules/SetROOTVersion.cmake, e.g. 6.42.00). Normalize the injected
# EXPECTED_VERSION into the dotted form that root-config --version reports:
# strip an optional leading "v" and convert "-" to ".".
test_version() {
    local out rc expected

    if ! command -v "${ROOT_CONFIG}" >/dev/null 2>&1; then
        printf 'FAIL: %s not found in PATH\n' "${ROOT_CONFIG}" >&2
        return 1
    fi

    expected="${EXPECTED_VERSION#v}"
    expected="${expected//-/.}"

    out="$("${ROOT_CONFIG}" --version 2>&1)"
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: %s --version exited %s: %s\n' "${ROOT_CONFIG}" "${rc}" "${out}" >&2
        return 1
    fi

    if [ "${out}" != "${expected}" ]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' "${expected}" "${out}" >&2
        return 1
    fi

    printf 'PASS: exact ROOT version %s\n' "${out}"
}

# Exercise the core data path ROOT is built for: write a TH1F histogram into a
# TFile, close it, then reopen and read it back. This mirrors ROOT's canonical
# tutorials/hsimple.C write/read pattern (TFile + TH1F). The macro is an
# unnamed macro (top-level block) so `root file.C` executes it directly; -q
# makes ROOT quit after processing instead of dropping into the prompt.
test_core_io() {
    local rc macro stdout_file stderr_file

    if ! command -v "${ROOT_BIN}" >/dev/null 2>&1; then
        printf 'FAIL: %s not found in PATH\n' "${ROOT_BIN}" >&2
        return 1
    fi

    WORKDIR="$(mktemp -d)"
    macro="${WORKDIR}/root_io_test.C"
    stdout_file="${WORKDIR}/core.stdout"
    stderr_file="${WORKDIR}/core.stderr"

    cat > "${macro}" <<'EOF'
{
    TFile *f = new TFile("root_io_test.root", "RECREATE");
    TH1F *h = new TH1F("h1", "h1", 10, 0.0, 10.0);
    h->Fill(3.5);
    h->Fill(3.5);
    h->Fill(7.5);
    h->Write();
    f->Close();

    TFile *f2 = new TFile("root_io_test.root", "READ");
    TH1F *h2 = (TH1F*)f2->Get("h1");
    std::cout << "ROOT_CORE_OK entries=" << h2->GetEntries() << std::endl;
    f2->Close();
}
EOF

    if ( cd "${WORKDIR}" && \
         "${ROOT_BIN}" -l -b -n -q "${macro}" \
             >"${stdout_file}" 2>"${stderr_file}" ); then
        :
    else
        rc=$?
        printf 'FAIL: %s macro run exited %s\n' "${ROOT_BIN}" "${rc}" >&2
        if [ -s "${stderr_file}" ]; then
            tail -n 20 "${stderr_file}" >&2
        fi
        return 1
    fi

    if grep -q 'ROOT_CORE_OK entries=3' "${stdout_file}"; then
        printf 'PASS: ROOT TFile write/read round trip (histogram entries=3)\n'
        return 0
    fi

    printf 'FAIL: write/read marker not found (expected "ROOT_CORE_OK entries=3")\n' >&2
    if [ -s "${stdout_file}" ]; then
        tail -n 20 "${stdout_file}" >&2
    fi
    return 1
}

main() {
    local failures=0

    test_version || failures=$((failures + 1))
    test_core_io || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi

    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
    return 1
}

main "$@"
