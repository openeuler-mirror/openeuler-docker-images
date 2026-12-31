#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

write_test_graph() {
    local graph_file="$1"
    printf '%s\n' \
        '4 4' \
        '2 4' \
        '1 3' \
        '2 4' \
        '3 1' > "${graph_file}"
}

test_version() {
    local graph_file output version

    if ! command -v graphchk >/dev/null 2>&1; then
        printf 'FAIL: binary not found: graphchk\n' >&2
        return 1
    fi

    graph_file="${WORK_DIR}/version.graph"
    write_test_graph "${graph_file}"

    if ! output="$(graphchk "${graph_file}" 2>&1)"; then
        printf 'FAIL: graphchk exited non-zero while reporting version: %s\n' "${output}" >&2
        return 1
    fi

    if [[ "${output}" =~ METIS[[:space:]]+([0-9]+\.[0-9]+\.[0-9]+) ]]; then
        version="${BASH_REMATCH[1]}"
    else
        printf 'FAIL: no METIS version found in graphchk output: %s\n' "${output}" >&2
        return 1
    fi

    if [[ "${version}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${version}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${version}"
}

test_graph_check() {
    local graph_file output

    if ! command -v graphchk >/dev/null 2>&1; then
        printf 'FAIL: binary not found: graphchk\n' >&2
        return 1
    fi

    graph_file="${WORK_DIR}/check.graph"
    write_test_graph "${graph_file}"

    if ! output="$(graphchk "${graph_file}" 2>&1)"; then
        printf 'FAIL: graphchk exited non-zero: %s\n' "${output}" >&2
        return 1
    fi

    if [[ "${output}" != *"The format of the graph is correct!"* ]]; then
        printf 'FAIL: graphchk did not confirm valid graph: %s\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: graphchk validates graph format\n'
}

test_partition() {
    local graph_file part_file output line count=0 seen0=0 seen1=0

    if ! command -v gpmetis >/dev/null 2>&1; then
        printf 'FAIL: binary not found: gpmetis\n' >&2
        return 1
    fi

    graph_file="${WORK_DIR}/partition.graph"
    part_file="${graph_file}.part.2"
    write_test_graph "${graph_file}"

    if ! output="$(gpmetis "${graph_file}" 2 2>&1)"; then
        printf 'FAIL: gpmetis exited non-zero: %s\n' "${output}" >&2
        return 1
    fi

    if [[ "${output}" != *"METIS ${EXPECTED_VERSION}"* ]]; then
        printf 'FAIL: gpmetis did not report expected METIS version: %s\n' "${output}" >&2
        return 1
    fi

    if [[ ! -f "${part_file}" ]]; then
        printf 'FAIL: partition file not created: %s\n' "${part_file}" >&2
        return 1
    fi

    while IFS= read -r line || [[ -n "${line}" ]]; do
        count=$((count + 1))
        case "${line}" in
            0) seen0=1 ;;
            1) seen1=1 ;;
            *)
                printf 'FAIL: invalid partition id <%s> in %s\n' "${line}" "${part_file}" >&2
                return 1
                ;;
        esac
    done < "${part_file}"

    if [[ "${count}" -ne 4 ]]; then
        printf 'FAIL: expected 4 partition entries, got %s\n' "${count}" >&2
        return 1
    fi

    if [[ "${seen0}" -ne 1 || "${seen1}" -ne 1 ]]; then
        printf 'FAIL: expected both partitions 0 and 1 to be assigned (seen0=%s seen1=%s)\n' \
            "${seen0}" "${seen1}" >&2
        return 1
    fi

    printf 'PASS: gpmetis partitions graph into two parts\n'
}

main() {
    local failures=0

    WORK_DIR="$(mktemp -d)"

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_graph_check; then
        failures=$((failures + 1))
    fi
    if ! test_partition; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
