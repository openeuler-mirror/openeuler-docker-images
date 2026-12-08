#!/bin/bash
set -euo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

PREFIX="/usr/local"
HEADER="${PREFIX}/include/KokkosCore_config.h"
EXPECTED_SERIES="${EXPECTED_VERSION%.*}"
WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/kokkos-test.XXXXXX")"

cleanup() {
    rm -rf "${WORKDIR}"
}
trap cleanup EXIT

fail() {
    printf 'FAIL: %s\n' "$*" >&2
}

read_macro() {
    sed -n "s/^#define $1[[:space:]]*//p" "${HEADER}" | tr -d '[:space:]'
}

test_version() {
    local major minor patch actual

    if [ ! -f "${HEADER}" ]; then
        fail "Kokkos version header not found at ${HEADER}"
        return 1
    fi

    major="$(read_macro KOKKOS_VERSION_MAJOR)"
    minor="$(read_macro KOKKOS_VERSION_MINOR)"
    patch="$(read_macro KOKKOS_VERSION_PATCH)"

    if [ -z "${major}" ] || [ -z "${minor}" ] || [ -z "${patch}" ]; then
        fail "could not parse KOKKOS_VERSION_* macros from ${HEADER}"
        return 1
    fi

    actual="${major}.${minor}.${patch}"
    if [ "${actual}" != "${EXPECTED_VERSION}" ]; then
        fail "version mismatch: expected=<${EXPECTED_VERSION}> actual=<${actual}>"
        return 1
    fi

    printf 'PASS: exact Kokkos version %s\n' "${actual}"
}

test_build_and_run() {
    local out rc config_log="${WORKDIR}/configure.log" build_log="${WORKDIR}/build.log"

    cat > "${WORKDIR}/main.cpp" <<'CPP'
#include <Kokkos_Core.hpp>
#include <cstdio>

int main(int argc, char* argv[]) {
  Kokkos::initialize(argc, argv);
  int sum = 0;
  Kokkos::parallel_reduce(
      "sum", 100,
      KOKKOS_LAMBDA(const int i, int& local_sum) { local_sum += i; },
      sum);
  const char* backend = Kokkos::DefaultExecutionSpace::name();
  Kokkos::finalize();
  std::printf("version=%d.%d.%d backend=%s sum=%d\n",
              KOKKOS_VERSION_MAJOR, KOKKOS_VERSION_MINOR, KOKKOS_VERSION_PATCH,
              backend, sum);
  return sum == 4950 ? 0 : 1;
}
CPP

    cat > "${WORKDIR}/CMakeLists.txt" <<'CMAKE'
cmake_minimum_required(VERSION 3.22)
project(kokkos_probe CXX)
set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
find_package(Kokkos ${KOKKOS_EXPECTED_SERIES} REQUIRED)
add_executable(kokkos_probe main.cpp)
target_link_libraries(kokkos_probe PRIVATE Kokkos::kokkos)
CMAKE

    if ! cmake -S "${WORKDIR}" -B "${WORKDIR}/build" \
            -DCMAKE_PREFIX_PATH="${PREFIX}" \
            -DKOKKOS_EXPECTED_SERIES="${EXPECTED_SERIES}" \
            >"${config_log}" 2>&1; then
        fail "cmake configure against ${PREFIX} failed"
        cat "${config_log}" >&2
        return 1
    fi

    if ! cmake --build "${WORKDIR}/build" -j"$(nproc)" >"${build_log}" 2>&1; then
        fail "compiling a Kokkos program failed"
        cat "${build_log}" >&2
        return 1
    fi

    if out="$("${WORKDIR}/build/kokkos_probe" 2>&1)"; then
        :
    else
        rc=$?
        fail "kokkos_probe exited ${rc}: ${out}"
        return 1
    fi

    printf '%s\n' "${out}"

    case "${out}" in
        *"version=${EXPECTED_VERSION} backend="*) ;;
        *)
            fail "runtime version mismatch: expected=<${EXPECTED_VERSION}> output=<${out}>"
            return 1
            ;;
    esac

    case "${out}" in
        *"backend=OpenMP sum="*) ;;
        *)
            fail "default execution space is not OpenMP: output=<${out}>"
            return 1
            ;;
    esac

    case "${out}" in
        *"sum=4950") ;;
        *)
            fail "parallel_reduce over 0..99 returned an unexpected sum: output=<${out}>"
            return 1
            ;;
    esac

    printf 'PASS: Kokkos program compiled, linked and ran a parallel_reduce on the OpenMP backend\n'
}

main() {
    local failures=0

    test_version || failures=$((failures + 1))
    test_build_and_run || failures=$((failures + 1))

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
