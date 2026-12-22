#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"
BINARY="uadk_tool"

test_version() {
    local output rc first_line second_line

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    if output="$("${BINARY}" dfx --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: version command exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    first_line="${output%%$'\n'*}"
    if [[ "${output}" == *$'\n'* ]]; then
        second_line="${output#*$'\n'}"
    else
        second_line=""
    fi

    if [[ "${first_line}" != "UADK version: ${EXPECTED_VERSION}.0" ]]; then
        printf 'FAIL: version mismatch: expected=<UADK version: %s.0> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${first_line}" >&2
        return 1
    fi

    if [[ "${second_line}" != "Released "* ]]; then
        printf 'FAIL: missing release line in version output: %s\n' \
            "${output}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s (%s)\n' "${first_line}" "${second_line}"
}

test_dfx_env() {
    local output rc line
    local expected_lines=(
        "WD_CIPHER_CTX_NUM=17"
        "WD_CIPHER_EPOLL_EN=1"
        "WD_AEAD_CTX_NUM=19"
        "WD_AEAD_EPOLL_EN=0"
        "WD_DIGEST_CTX_NUM=23"
        "WD_DIGEST_EPOLL_EN=1"
    )

    if output="$(WD_CIPHER_CTX_NUM=17 \
        WD_CIPHER_EPOLL_EN=1 \
        WD_AEAD_CTX_NUM=19 \
        WD_AEAD_EPOLL_EN=0 \
        WD_DIGEST_CTX_NUM=23 \
        WD_DIGEST_EPOLL_EN=1 \
        "${BINARY}" dfx --env sec 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: dfx --env exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    for line in "${expected_lines[@]}"; do
        if [[ $'\n'"${output}"$'\n' != *$'\n'"${line}"$'\n'* ]]; then
            printf 'FAIL: missing expected line <%s> in dfx --env sec output: %s\n' \
                "${line}" "${output}" >&2
            return 1
        fi
    done

    printf 'PASS: dfx --env sec reports configured sec module variables\n'
}

test_dfx_env_unset() {
    local output rc line
    local expected_lines=(
        "WD_CIPHER_CTX_NUM=17"
        "not found the WD_CIPHER_EPOLL_EN env config!"
        "not found the WD_AEAD_CTX_NUM env config!"
        "not found the WD_AEAD_EPOLL_EN env config!"
        "not found the WD_DIGEST_CTX_NUM env config!"
        "not found the WD_DIGEST_EPOLL_EN env config!"
    )

    if output="$(
        unset WD_CIPHER_EPOLL_EN WD_AEAD_CTX_NUM WD_AEAD_EPOLL_EN \
              WD_DIGEST_CTX_NUM WD_DIGEST_EPOLL_EN
        WD_CIPHER_CTX_NUM=17 "${BINARY}" dfx --env sec 2>&1
    )"; then
        :
    else
        rc=$?
        printf 'FAIL: dfx --env with unset variables exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    for line in "${expected_lines[@]}"; do
        if [[ $'\n'"${output}"$'\n' != *$'\n'"${line}"$'\n'* ]]; then
            printf 'FAIL: missing expected line <%s> in dfx --env unset output: %s\n' \
                "${line}" "${output}" >&2
            return 1
        fi
    done

    printf 'PASS: dfx --env sec reports unset variables with the not-found message\n'
}

test_dfx_dir() {
    local output rc expected

    expected="exe path: /usr/local/bin/uadk_tool"

    if output="$("${BINARY}" dfx --dir 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: dfx --dir exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${expected}" ]]; then
        printf 'FAIL: dfx --dir mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    printf 'PASS: dfx --dir resolves installed uadk_tool path\n'
}

test_install_artifacts() {
    local header pc_file line
    local found_version="" found_prefix="" found_libdir="" found_includedir="" found_ldconf=0

    if [[ ! -x /usr/local/bin/uadk_tool ]]; then
        printf 'FAIL: missing executable /usr/local/bin/uadk_tool\n' >&2
        return 1
    fi

    if [[ ! -e /usr/local/lib/libwd.so.2 || ! -e /usr/local/lib/libwd.so ]]; then
        printf 'FAIL: missing libwd shared library or linker symlink under /usr/local/lib\n' >&2
        return 1
    fi

    if [[ ! -e /usr/local/lib/libwd_crypto.so || ! -e /usr/local/lib/libwd_comp.so ]]; then
        printf 'FAIL: missing libwd_crypto or libwd_comp shared library under /usr/local/lib\n' >&2
        return 1
    fi

    for header in /usr/local/include/uadk/wd.h /usr/local/include/uadk/wd_cipher.h \
        /usr/local/include/uadk/wd_aead.h /usr/local/include/uadk/wd_digest.h; do
        if [[ ! -r "${header}" ]]; then
            printf 'FAIL: missing installed header: %s\n' "${header}" >&2
            return 1
        fi
    done

    pc_file="/usr/local/lib/pkgconfig/libwd.pc"
    if [[ ! -r "${pc_file}" ]]; then
        printf 'FAIL: missing pkg-config metadata: %s\n' "${pc_file}" >&2
        return 1
    fi
    while IFS= read -r line || [[ -n "${line}" ]]; do
        case "${line}" in
            "Version: ${EXPECTED_VERSION}") found_version="${line}" ;;
            "prefix=/usr/local") found_prefix="${line}" ;;
            "libdir=\${exec_prefix}/lib") found_libdir="${line}" ;;
            "includedir=\${prefix}/include") found_includedir="${line}" ;;
        esac
    done < "${pc_file}"

    if [[ "${found_version}" != "Version: ${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: pkg-config version mismatch: expected=<Version: %s> file=%s\n' \
            "${EXPECTED_VERSION}" "${pc_file}" >&2
        return 1
    fi
    if [[ -z "${found_prefix}" || -z "${found_libdir}" || -z "${found_includedir}" ]]; then
        printf 'FAIL: pkg-config prefix/libdir/includedir missing in %s\n' "${pc_file}" >&2
        return 1
    fi

    if [[ ! -r /etc/ld.so.conf.d/uadk.conf ]]; then
        printf 'FAIL: missing ldconfig configuration /etc/ld.so.conf.d/uadk.conf\n' >&2
        return 1
    fi
    while IFS= read -r line || [[ -n "${line}" ]]; do
        if [[ "${line}" == "/usr/local/lib" ]]; then
            found_ldconf=1
        fi
    done < /etc/ld.so.conf.d/uadk.conf
    if (( found_ldconf == 0 )); then
        printf 'FAIL: /etc/ld.so.conf.d/uadk.conf does not register /usr/local/lib\n' >&2
        return 1
    fi

    printf 'PASS: installed library, headers, pkg-config metadata and ldconfig wiring\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_dfx_env; then
        failures=$((failures + 1))
    fi
    if ! test_dfx_env_unset; then
        failures=$((failures + 1))
    fi
    if ! test_dfx_dir; then
        failures=$((failures + 1))
    fi
    if ! test_install_artifacts; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
