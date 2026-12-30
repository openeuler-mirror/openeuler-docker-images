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

ensure_work_dir() {
    if [[ -z "${WORK_DIR}" ]]; then
        WORK_DIR="$(mktemp -d)"
    fi
}

test_library_version() {
    local output rc actual

    ensure_work_dir
    cat > "${WORK_DIR}/version_probe.cc" <<'EOF'
#include <benchmark/benchmark.h>
#include <iostream>

int main() {
  std::cout << benchmark::GetBenchmarkVersion() << std::endl;
  return 0;
}
EOF

    if output="$(g++ -std=c++17 "${WORK_DIR}/version_probe.cc" \
        -lbenchmark -lpthread -o "${WORK_DIR}/version_probe" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: compiling version probe against libbenchmark failed (rc=%s): %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if output="$("${WORK_DIR}/version_probe" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: version probe exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    actual="${output#v}"
    if [[ "${actual}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: library version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact library version: %s\n' "${output}"
}

test_benchmark_execution() {
    local output rc json_version

    ensure_work_dir
    cat > "${WORK_DIR}/bench_probe.cc" <<'EOF'
#include <benchmark/benchmark.h>
#include <string>

static void BM_Add(benchmark::State& state) {
  for (auto _ : state) {
    volatile int value = 1 + 2;
    (void)value;
  }
}
BENCHMARK(BM_Add);

static void BM_Other(benchmark::State& state) {
  for (auto _ : state) {
    std::string value("benchmark");
    (void)value;
  }
}
BENCHMARK(BM_Other);

BENCHMARK_MAIN();
EOF

    if output="$(g++ -std=c++17 "${WORK_DIR}/bench_probe.cc" \
        -lbenchmark -lpthread -o "${WORK_DIR}/bench_probe" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: compiling benchmark program against libbenchmark failed (rc=%s): %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if output="$("${WORK_DIR}/bench_probe" --benchmark_filter='^BM_Add$' \
        --benchmark_format=json 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: benchmark run exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != *"BM_Add"* ]]; then
        printf 'FAIL: benchmark JSON missing selected benchmark BM_Add: %s\n' \
            "${output}" >&2
        return 1
    fi

    if [[ "${output}" == *"BM_Other"* ]]; then
        printf 'FAIL: benchmark filter did not exclude BM_Other: %s\n' \
            "${output}" >&2
        return 1
    fi

    if [[ "${output}" != *'"run_type": "iteration"'* ]]; then
        printf 'FAIL: benchmark JSON missing real iteration run_type: %s\n' \
            "${output}" >&2
        return 1
    fi

    if [[ "${output}" =~ \"library_version\":[[:space:]]*\"([^\"]*)\" ]]; then
        json_version="${BASH_REMATCH[1]}"
    else
        printf 'FAIL: benchmark JSON missing library_version field: %s\n' \
            "${output}" >&2
        return 1
    fi

    if [[ "${json_version#v}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: JSON library_version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${json_version}" >&2
        return 1
    fi

    printf 'PASS: benchmark compiled, filtered, executed and reported JSON results\n'
}

main() {
    local failures=0

    if ! test_library_version; then
        failures=$((failures + 1))
    fi
    if ! test_benchmark_execution; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
