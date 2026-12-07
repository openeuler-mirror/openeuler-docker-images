#!/bin/bash
# KunpengTest functional test for GrADS (Grid Analysis and Display System).
#
# CI runs this inside the image under test with --entrypoint bash and the
# script directory mounted read-only at /tmp/eptest. Injected env vars:
# EXPECTED_VERSION, DOCKER_NAMESPACE, DOCKER_PACKAGE, DOCKER_TAG, DOCKER_IMAGE.
#
# GrADS is a batch/interactive CLI. The Dockerfile installs it with
# `./configure --prefix=/usr/local && make install`, so the executable is
# grads and its support data lives under GADDIR (/usr/local/lib/grads/data).
# `grads -help` prints the compiled version (src/grads.c command_line_help),
# which is compared exactly against EXPECTED_VERSION. A real GrADS script is
# then executed in batch mode to exercise the scripting/expression engine.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

GRADS_BIN="grads"
WORKDIR=""

cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

find_grads() {
    local name="$1" p
    command -v "${name}" 2>/dev/null && return 0
    for p in /usr/local/bin/"${name}" /usr/bin/"${name}" /bin/"${name}"; do
        if [ -x "${p}" ]; then
            printf '%s\n' "${p}"
            return 0
        fi
    done
    return 1
}

test_version() {
    local bin out ver
    if ! bin="$(find_grads "${GRADS_BIN}")"; then
        printf 'FAIL: %s binary not found\n' "${GRADS_BIN}"
        return 1
    fi
    out="$("${bin}" -help 2>&1 || true)"
    ver="$(printf '%s\n' "${out}" \
        | sed -n 's/^Command line options for GrADS version \(.*\):[[:space:]]*$/\1/p' \
        | head -n 1)"
    if [ "${ver}" = "${EXPECTED_VERSION}" ]; then
        printf 'PASS: grads -help reports exactly version %s\n' "${ver}"
        return 0
    fi
    printf 'FAIL: expected GrADS version %s, got "%s"\n' "${EXPECTED_VERSION}" "${ver}"
    return 1
}

test_script_interpreter() {
    local bin script out
    if ! bin="$(find_grads "${GRADS_BIN}")"; then
        printf 'FAIL: %s binary not found\n' "${GRADS_BIN}"
        return 1
    fi
    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/grads-test.XXXXXX")" || {
        printf 'FAIL: could not create temporary work directory\n'
        return 1
    }
    script="${WORKDIR}/sum.gs"
    cat > "${script}" <<'EOF'
total = 0
i = 1
while (i <= 10)
  total = total + i
  i = i + 1
endwhile
say "SUM="total
quit
EOF
    out="$("${bin}" -blc "run ${script}" 2>&1 || true)"
    if printf '%s\n' "${out}" | grep -qx 'SUM=55'; then
        printf 'PASS: GrADS batch script evaluated loop sum 1..10 and printed SUM=55\n'
        return 0
    fi
    printf 'FAIL: expected SUM=55 from GrADS script, got: %s\n' \
        "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-200)"
    return 1
}

main() {
    local failures=0
    test_version            || failures=$((failures + 1))
    test_script_interpreter || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"
