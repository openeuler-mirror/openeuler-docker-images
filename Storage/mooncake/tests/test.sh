#!/bin/bash
# KunpengTest functional test for mooncake (KVCache.AI transfer engine tools).
#
# The image builds Mooncake from source (Dockerfile: git clone
# --branch "v${VERSION}.post1", cmake/make) and installs three gflags-based
# benchmark/validation CLI tools under /usr/local/bin:
#   transfer_engine_bench, transfer_engine_validator, transfer_engine_bench_with_notify
# These are batch/benchmark tools (the default CMD is `transfer_engine_bench
# --help`). The cases below exercise the version, the installed tool set, the
# gflags help surface and a real argument-dispatch code path. A live
# initiator<->target transfer is deliberately not attempted: with
# USE_ETCD/USE_HTTP/USE_REDIS all OFF the metadata server is P2P-handshake only
# and a real transfer needs a multi-node RDMA/TCP setup (see README usage).

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

find_bin() {
    local name="$1" p
    command -v "${name}" 2>/dev/null && return 0
    for p in /usr/local/bin/${name} /usr/bin/${name} /bin/${name}; do
        if [ -x "${p}" ]; then
            printf '%s\n' "${p}"
            return 0
        fi
    done
    return 1
}

test_version() {
    local bin out reported
    bin="$(find_bin transfer_engine_bench)" || {
        printf 'FAIL: transfer_engine_bench not found\n'
        return 1
    }
    # gflags' built-in --version flag (gflags_reporting.cc ShowVersion) prints
    # the program short name when the app never calls gflags::SetVersionString,
    # which is the case for Mooncake's benchmark tools.
    out="$("${bin}" --version 2>&1 || true)"
    reported="$(printf '%s' "${out}" | tr -d '[:space:]')"
    if [ "${reported}" = "${EXPECTED_VERSION}" ]; then
        printf 'PASS: transfer_engine_bench reports exact version %s\n' "${EXPECTED_VERSION}"
        return 0
    fi
    printf "FAIL: expected version '%s', got '%s'\n" "${EXPECTED_VERSION}" "${reported}"
    return 1
}

test_tools_present() {
    local tool
    for tool in transfer_engine_bench transfer_engine_validator transfer_engine_bench_with_notify; do
        if ! find_bin "${tool}" >/dev/null 2>&1; then
            printf 'FAIL: required tool %s not found\n' "${tool}"
            return 1
        fi
    done
    printf 'PASS: transfer_engine_bench, transfer_engine_validator and transfer_engine_bench_with_notify are installed\n'
    return 0
}

test_bench_help() {
    local bin out flag
    bin="$(find_bin transfer_engine_bench)" || {
        printf 'FAIL: transfer_engine_bench not found\n'
        return 1
    }
    # --help is gflags' built-in reporting flag; it enumerates every DEFINE_*
    # flag registered by transfer_engine_bench.cpp and exits non-zero.
    out="$("${bin}" --help 2>&1 || true)"
    for flag in metadata_server mode protocol local_server_name; do
        if ! printf '%s' "${out}" | grep -q -- "${flag}"; then
            printf 'FAIL: transfer_engine_bench --help does not document flag %s\n' "${flag}"
            return 1
        fi
    done
    printf 'PASS: transfer_engine_bench --help documents core flags (metadata_server/mode/protocol/local_server_name)\n'
    return 0
}

test_mode_dispatch() {
    local bin out rc
    bin="$(find_bin transfer_engine_bench)" || {
        printf 'FAIL: transfer_engine_bench not found\n'
        return 1
    }
    # main() in transfer_engine_bench.cpp dispatches on FLAGS_mode and, for a
    # value other than initiator/target, logs "Unsupported mode" and exits
    # with EXIT_FAILURE. This proves real flag parsing + dispatch, not --help.
    out="$("${bin}" --mode=bogus 2>&1)"
    rc=$?
    if [ "${rc}" -ne 0 ] && printf '%s' "${out}" | grep -q 'Unsupported mode'; then
        printf 'PASS: transfer_engine_bench rejects unsupported mode (exit %s)\n' "${rc}"
        return 0
    fi
    printf 'FAIL: expected --mode=bogus to fail with Unsupported mode, exit %s, output: %s\n' \
        "${rc}" "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-200)"
    return 1
}

main() {
    local failures=0
    test_version || failures=$((failures + 1))
    test_tools_present || failures=$((failures + 1))
    test_bench_help || failures=$((failures + 1))
    test_mode_dispatch || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"