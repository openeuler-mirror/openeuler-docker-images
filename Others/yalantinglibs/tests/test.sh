#!/bin/bash
# KunpengTest: version-evidence=upstream
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

INCLUDE_DIR="/usr/local/include/ylt"
CMAKE_CONFIG="/usr/local/lib/cmake/yalantinglibs/yalantinglibsConfig.cmake"
LICENSE_DIR="/usr/local/share/licenses/yalantinglibs"
WORKDIR=""

cleanup() {
    if [[ -n "${WORKDIR}" && -d "${WORKDIR}" ]]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

test_install_layout() {
    local missing=0
    local path

    for path in \
        "${INCLUDE_DIR}/struct_pack.hpp" \
        "${INCLUDE_DIR}/version.hpp" \
        "${CMAKE_CONFIG}" \
        "${LICENSE_DIR}/LICENSE" \
        "${LICENSE_DIR}/NOTICE"; do
        if [[ ! -f "${path}" ]]; then
            printf 'FAIL: required file not found: %s\n' "${path}" >&2
            missing=$((missing + 1))
        fi
    done

    if (( missing > 0 )); then
        return 1
    fi

    printf 'PASS: yaLanTingLibs headers, CMake config and licenses installed\n'
}

test_cmake_find_package() {
    local proj="${WORKDIR}/consumer"
    local output

    mkdir -p "${proj}"
    cat > "${proj}/CMakeLists.txt" <<'EOF'
cmake_minimum_required(VERSION 3.15)
project(ylt_consumer CXX)

find_package(yalantinglibs CONFIG REQUIRED)

add_executable(consumer main.cpp)
target_link_libraries(consumer PRIVATE yalantinglibs::yalantinglibs)
EOF

    cat > "${proj}/main.cpp" <<'EOF'
#include <iostream>
#include <ylt/struct_pack.hpp>

struct point {
  int x;
  int y;
};

int main() {
  point p{3, 4};
  auto buffer = struct_pack::serialize(p);
  auto restored = struct_pack::deserialize<point>(buffer);
  if (!restored) {
    return 1;
  }
  std::cout << restored.value().x << "," << restored.value().y << std::endl;
  return 0;
}
EOF

    if ! cmake -S "${proj}" -B "${proj}/build" 2>"${WORKDIR}/cmake.err"; then
        printf 'FAIL: cmake configure failed:\n' >&2
        cat "${WORKDIR}/cmake.err" >&2
        return 1
    fi

    if ! cmake --build "${proj}/build" 2>"${WORKDIR}/build.err"; then
        printf 'FAIL: cmake build failed:\n' >&2
        cat "${WORKDIR}/build.err" >&2
        return 1
    fi

    if ! output="$("${proj}/build/consumer" 2>&1)"; then
        printf 'FAIL: consumer binary failed: %s\n' "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "3,4" ]]; then
        printf 'FAIL: consumer output mismatch: expected=<3,4> actual=<%s>\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: find_package(yalantinglibs) consumer compiled and ran\n'
}

test_struct_pack_roundtrip() {
    local src="${WORKDIR}/struct_pack_probe.cpp"
    local bin="${WORKDIR}/struct_pack_probe"
    local output expected="1|hello struct pack|20|1024.42"

    cat > "${src}" <<'EOF'
#include <iostream>
#include <string>
#include <vector>
#include <ylt/struct_pack.hpp>

struct person {
  int64_t id;
  std::string name;
  int age;
  double salary;
};

int main() {
  person p{1, "hello struct pack", 20, 1024.42};
  std::vector<char> buffer = struct_pack::serialize(p);
  auto restored = struct_pack::deserialize<person>(buffer);
  if (!restored) {
    return 1;
  }
  const auto& q = restored.value();
  std::cout << q.id << "|" << q.name << "|" << q.age << "|" << q.salary << std::endl;
  return 0;
}
EOF

    if ! g++ -std=c++20 -I/usr/local/include "${src}" -pthread -ldl -o "${bin}" 2>"${WORKDIR}/struct_pack.err"; then
        printf 'FAIL: could not compile struct_pack probe:\n' >&2
        cat "${WORKDIR}/struct_pack.err" >&2
        return 1
    fi

    if ! output="$("${bin}" 2>&1)"; then
        printf 'FAIL: struct_pack probe exited non-zero: %s\n' "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${expected}" ]]; then
        printf 'FAIL: struct_pack roundtrip mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    printf 'PASS: struct_pack serialize/deserialize roundtrip\n'
}

main() {
    local failures=0

    WORKDIR="$(mktemp -d)"
    if [[ ! -d "${WORKDIR}" ]]; then
        printf 'FAIL: cannot create temporary working directory\n' >&2
        return 1
    fi

    if ! test_install_layout; then
        failures=$((failures + 1))
    fi
    if ! test_cmake_find_package; then
        failures=$((failures + 1))
    fi
    if ! test_struct_pack_roundtrip; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
