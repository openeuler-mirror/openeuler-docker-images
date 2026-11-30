#!/bin/bash
# KunpengTest functional test for KOBAS 3.0.3 (legacy per-task interface).
#
# CI executes this file inside the image under test with `--entrypoint bash`
# and the script directory mounted read-only at /tmp/eptest. Injected env vars:
# EXPECTED_VERSION (image version dir name, e.g. "3.0.3"), DOCKER_NAMESPACE,
# DOCKER_PACKAGE, DOCKER_TAG, DOCKER_IMAGE.
#
# The 3.0.3 image is the bioconda "kobas" package installed in the conda env
# "kobas" (Python 2.7). Its entry points are the legacy per-task commands
# kobas-annotate / kobas-identify / kobas-run (see Dockerfile line 58-60 and
# the console_scripts entry points in kobas.scripts.run). The full annotation
# pipeline requires external KOBAS databases (sqlite3/organism.db + species.db)
# and BLAST databases which the image does not ship, so an end-to-end
# annotation run cannot be exercised offline. We instead verify:
#   1. the exact installed package version from package metadata,
#   2. the three console scripts are wired and print their usage help,
#   3. KOBAS's own FASTA input parser (Biopython SeqIO-backed kobas.fasta) on
#      the valid/malformed data path that `kobas-annotate` applies to input.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

APP_NAME="kobas"
ANNOTATE_BIN="kobas-annotate"
IDENTIFY_BIN="kobas-identify"
RUN_BIN="kobas-run"

WORKDIR=""
cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

# The legacy KOBAS CLI has no --version flag and runs on Python 2.7, where
# importlib.metadata does not exist. Read the installed distribution version
# from package metadata (setup.py declares version='3.0.3').
app_version_output() {
    python -c "import pkg_resources; print(pkg_resources.get_distribution('${APP_NAME}').version)" 2>/dev/null
}

test_version() {
    local out
    out="$(app_version_output)"
    if [ -z "${out}" ]; then
        printf 'FAIL: could not read installed %s package version\n' "${APP_NAME}"
        return 1
    fi
    if [ "${out}" != "${EXPECTED_VERSION}" ]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${out}"
        return 1
    fi
    printf 'PASS: exact %s package version: %s\n' "${APP_NAME}" "${out}"
}

# Each legacy command is an OptionParser-based script whose `-h` prints the
# command's usage/options to stdout and exits 0. Assert a command-specific
# marker from the help text to prove the right entry point is wired up.
test_cli_commands() {
    local entry cmd marker out rc
    for entry in "${ANNOTATE_BIN}:list available species" \
                 "${IDENTIFY_BIN}:foreground file" \
                 "${RUN_BIN}:run_kobas.py"; do
        cmd="${entry%%:*}"
        marker="${entry#*:}"
        out="$("${cmd}" -h 2>&1)"
        rc=$?
        if [ "${rc}" -ne 0 ]; then
            printf 'FAIL: %s -h exited %s\n' "${cmd}" "${rc}"
            return 1
        fi
        case "${out}" in
            *"${marker}"*) ;;
            *)
                printf 'FAIL: %s -h output missing "%s"\n' "${cmd}" "${marker}"
                return 1
                ;;
        esac
    done
    printf 'PASS: kobas-annotate/identify/run print their usage help\n'
}

# kobas-annotate feeds user FASTA input to kobas.fasta.verify() (Biopython
# SeqIO.parse). Exercise that data path: a well-formed FASTA parses cleanly,
# a headerless file is rejected.
test_fasta_parser() {
    local valid_fa bad_fa out rc
    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/kobas-test.XXXXXX")"
    valid_fa="${WORKDIR}/valid.fasta"
    bad_fa="${WORKDIR}/bad.fasta"

    cat > "${valid_fa}" <<'FASTA_EOF'
>seq1 sample sequence
MKTAYIAKQRQISFVKSHFSRQDILDLWIYHTQGYFP
>seq2 sample sequence
MKTAYIAKQRQISFVKSHFSRQDILDLWIYHTQGYFP
FASTA_EOF

    printf 'this line has no fasta header\nno sequence record here\n' > "${bad_fa}"

    out="$(python -c 'import sys; from kobas import fasta; fasta.verify(open(sys.argv[1]))' "${valid_fa}" 2>&1)"
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: kobas.fasta.verify rejected a valid FASTA (exit %s): %s\n' \
            "${rc}" "${out}"
        return 1
    fi

    out="$(python -c 'import sys; from kobas import fasta; fasta.verify(open(sys.argv[1]))' "${bad_fa}" 2>&1)"
    rc=$?
    if [ "${rc}" -eq 0 ]; then
        printf 'FAIL: kobas.fasta.verify accepted a malformed FASTA\n'
        return 1
    fi

    printf 'PASS: kobas.fasta.verify accepts valid FASTA and rejects malformed input\n'
}

main() {
    local failures=0
    test_version      || failures=$((failures + 1))
    test_cli_commands || failures=$((failures + 1))
    test_fasta_parser || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"
