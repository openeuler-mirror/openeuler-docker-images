#!/bin/bash
# KunpengTest functional test for Apache Arrow C++ (library / development image).
#
# The Dockerfile builds arrow from source (branch maint-${VERSION}) and
# `make install DESTDIR=/usr/local` the C++ libraries + headers. The image is
# documented as an Arrow development environment, so the meaningful functional
# check is to compile and run a small program against the installed headers and
# shared library, then assert a real columnar data path and the runtime version.
#
# Version evidence: arrow::GetBuildInfo().version_string is filled by the build
# from ARROW_VERSION (set in cpp/CMakeLists.txt to the release version) and is
# the authoritative runtime version of the loaded library, so it is compared
# exactly against EXPECTED_VERSION.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORKDIR=""
PROGRAM=""
CXX_BIN=""
INC_DIR=""
LIB_DIR=""
OUTPUT=""

cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

find_cxx() {
    CXX_BIN="$(command -v g++ 2>/dev/null)"
    [ -n "${CXX_BIN}" ] && return 0
    CXX_BIN="$(command -v c++ 2>/dev/null)"
    [ -n "${CXX_BIN}" ] && return 0
    return 1
}

find_inc_dir() {
    local p found
    for p in /usr/local/usr/local/include /usr/local/include /usr/include; do
        if [ -f "${p}/arrow/api.h" ]; then
            INC_DIR="${p}"
            return 0
        fi
    done
    found="$(find /usr/local /usr -type f -name api.h -path '*/arrow/api.h' 2>/dev/null | head -n 1)"
    if [ -n "${found}" ]; then
        INC_DIR="$(dirname "$(dirname "${found}")")"
        return 0
    fi
    return 1
}

find_lib_dir() {
    local p found
    for p in /usr/local/usr/local/lib64 /usr/local/usr/local/lib /usr/local/lib64 \
             /usr/local/lib /usr/lib64 /usr/lib; do
        if [ -f "${p}/libarrow.so" ]; then
            LIB_DIR="${p}"
            return 0
        fi
    done
    found="$(find /usr/local /usr -type f -name 'libarrow.so*' 2>/dev/null | head -n 1)"
    if [ -n "${found}" ]; then
        LIB_DIR="$(dirname "${found}")"
        return 0
    fi
    return 1
}

build_program() {
    WORKDIR="$(mktemp -d)" || return 1
    PROGRAM="${WORKDIR}/arrow_probe"
    cat > "${WORKDIR}/probe.cc" <<'EOF'
#include <arrow/api.h>
#include <iostream>
#include <memory>

int main() {
    std::cout << arrow::GetBuildInfo().version_string << "\n";

    arrow::Int64Builder builder;
    if (!builder.Append(10).ok()) return 1;
    if (!builder.Append(20).ok()) return 2;
    if (!builder.Append(30).ok()) return 3;

    std::shared_ptr<arrow::Array> array;
    if (!builder.Finish(&array).ok()) return 4;
    if (array->length() != 3) return 5;

    auto typed = std::static_pointer_cast<arrow::Int64Array>(array);
    std::cout << typed->Value(0) << "," << typed->Value(1) << ","
              << typed->Value(2) << "\n";
    return 0;
}
EOF
    "${CXX_BIN}" -std=c++20 -I"${INC_DIR}" "${WORKDIR}/probe.cc" \
        -L"${LIB_DIR}" -Wl,-rpath,"${LIB_DIR}" -larrow -o "${PROGRAM}" \
        >"${WORKDIR}/build.log" 2>&1
}

test_version() {
    local ver
    ver="$(printf '%s\n' "${OUTPUT}" | sed -n '1p')"
    if [ -z "${ver}" ]; then
        printf 'FAIL: arrow::GetBuildInfo() returned no version string\n'
        return 1
    fi
    if [ "${ver}" = "${EXPECTED_VERSION}" ]; then
        printf 'PASS: exact Arrow runtime version %s\n' "${ver}"
        return 0
    fi
    printf 'FAIL: expected Arrow version %s, got %s\n' "${EXPECTED_VERSION}" "${ver}"
    return 1
}

test_core_function() {
    local val
    val="$(printf '%s\n' "${OUTPUT}" | sed -n '2p')"
    if [ "${val}" = "10,20,30" ]; then
        printf 'PASS: built an Int64 columnar array and read back values 10,20,30\n'
        return 0
    fi
    printf 'FAIL: unexpected Arrow array read-back: %s\n' "${val}"
    return 1
}

main() {
    local failures=0

    if ! find_cxx; then
        printf 'FATAL: no C++ compiler (g++/c++) found\n'
        return 1
    fi
    if ! find_inc_dir; then
        printf 'FATAL: Arrow headers (arrow/api.h) not found\n'
        return 1
    fi
    if ! find_lib_dir; then
        printf 'FATAL: Arrow shared library (libarrow.so) not found\n'
        return 1
    fi
    if ! build_program; then
        printf 'FATAL: failed to compile Arrow probe: %s\n' \
            "$(sed -n '1,5p' "${WORKDIR}/build.log" 2>/dev/null | tr '\n' ' ')"
        return 1
    fi

    OUTPUT="$("${PROGRAM}" 2>&1 || true)"

    test_version || failures=$((failures + 1))
    test_core_function || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"
