#!/bin/bash

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BOOST_PREFIX="/usr/local"
CXX="${CXX:-g++}"
WORK_DIR="${TMPDIR:-/tmp}/boost-test-$$"

mkdir -p "${WORK_DIR}"
export LD_LIBRARY_PATH="${BOOST_PREFIX}/lib${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}"

cleanup() {
    rm -rf "${WORK_DIR}"
}
trap cleanup EXIT

fail() {
    printf 'FAIL: %s\n' "$*" >&2
}

test_version() {
    local out rc lib_version version_number

    if ! command -v "${CXX}" >/dev/null 2>&1; then
        fail "C++ compiler not found: ${CXX}"
        return 1
    fi

    cat >"${WORK_DIR}/version_probe.cpp" <<'EOF'
#include <boost/version.hpp>
#include <iostream>

int main() {
    std::cout << (BOOST_VERSION / 100000) << "."
              << ((BOOST_VERSION / 100) % 1000) << "."
              << (BOOST_VERSION % 100) << "\n";
    std::cout << BOOST_LIB_VERSION << "\n";
    std::cout << BOOST_VERSION << "\n";
    return 0;
}
EOF

    if ! "${CXX}" -std=c++17 -I"${BOOST_PREFIX}/include" \
        "${WORK_DIR}/version_probe.cpp" \
        -o "${WORK_DIR}/version_probe" >"${WORK_DIR}/version_compile.log" 2>&1; then
        fail "failed to compile the Boost version probe"
        cat "${WORK_DIR}/version_compile.log" >&2
        return 1
    fi

    if out="$("${WORK_DIR}/version_probe" 2>&1)"; then
        :
    else
        rc=$?
        fail "version probe exited ${rc}: ${out}"
        return 1
    fi

    lib_version="$(printf '%s\n' "${out}" | sed -n '2p')"
    version_number="$(printf '%s\n' "${out}" | sed -n '3p')"
    out="$(printf '%s\n' "${out}" | sed -n '1p')"

    if [ "${out}" = "${EXPECTED_VERSION}" ]; then
        printf 'PASS: exact Boost version %s (BOOST_LIB_VERSION=%s, BOOST_VERSION=%s)\n' \
            "${out}" "${lib_version}" "${version_number}"
        return 0
    fi

    fail "Boost version mismatch: expected<${EXPECTED_VERSION}> actual<${out}> (BOOST_LIB_VERSION=${lib_version}, BOOST_VERSION=${version_number})"
    return 1
}

test_filesystem_io() {
    local data_file="${WORK_DIR}/fs_probe_data.txt"
    local payload="boost-filesystem-probe"
    local output rc expected

    cat >"${WORK_DIR}/fs_probe.cpp" <<'EOF'
#include <boost/filesystem.hpp>
#include <boost/filesystem/fstream.hpp>
#include <iostream>
#include <string>

int main(int argc, char** argv) {
    if (argc != 3) {
        return 2;
    }

    boost::filesystem::path p(argv[1]);
    const std::string payload(argv[2]);

    {
        boost::filesystem::ofstream out(p, std::ios_base::out | std::ios_base::trunc);
        if (!out) {
            return 3;
        }
        out.write(payload.data(), static_cast<std::streamsize>(payload.size()));
        out.flush();
        if (!out) {
            return 4;
        }
    }

    if (!boost::filesystem::exists(p)) {
        return 5;
    }
    if (!boost::filesystem::is_regular_file(p)) {
        return 6;
    }

    std::string content;
    {
        boost::filesystem::ifstream in(p);
        if (!in) {
            return 7;
        }
        std::getline(in, content);
        if (in.bad()) {
            return 8;
        }
    }

    std::cout << content << "\n";
    std::cout << boost::filesystem::file_size(p) << "\n";
    return content == payload ? 0 : 9;
}
EOF

    if ! "${CXX}" -std=c++17 -I"${BOOST_PREFIX}/include" \
        "${WORK_DIR}/fs_probe.cpp" \
        -o "${WORK_DIR}/fs_probe" \
        -L"${BOOST_PREFIX}/lib" -lboost_filesystem >"${WORK_DIR}/fs_compile.log" 2>&1; then
        fail "failed to compile/link the Boost.Filesystem probe"
        cat "${WORK_DIR}/fs_compile.log" >&2
        return 1
    fi

    if output="$("${WORK_DIR}/fs_probe" "${data_file}" "${payload}" 2>&1)"; then
        :
    else
        rc=$?
        fail "Boost.Filesystem probe exited ${rc}: ${output}"
        return 1
    fi

    expected="${payload}"$'\n'"${#payload}"
    if [[ "${output}" != "${expected}" ]]; then
        fail "Boost.Filesystem write/read-back mismatch: expected<${payload}, size=${#payload}> actual<${output//$'\n'/, }>"
        return 1
    fi

    printf 'PASS: Boost.Filesystem write, stat and read-back: %s (%s bytes)\n' \
        "${payload}" "${#payload}"
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_filesystem_io; then
        failures=$((failures + 1))
    fi

    if ((failures > 0)); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
