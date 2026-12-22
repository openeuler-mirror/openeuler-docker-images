#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="ax"
SERVER_BINARY="ax-server"
WORK_DIR=""
BOUNDED_PID=""
BOUNDED_WATCHDOG_PID=""
RUN_RC=0
RUN_TIMED_OUT=0

cleanup() {
    if [[ -n "${BOUNDED_WATCHDOG_PID}" ]]; then
        kill "${BOUNDED_WATCHDOG_PID}" 2>/dev/null
        wait "${BOUNDED_WATCHDOG_PID}" 2>/dev/null
    fi
    if [[ -n "${BOUNDED_PID}" ]]; then
        kill "${BOUNDED_PID}" 2>/dev/null
        wait "${BOUNDED_PID}" 2>/dev/null
    fi
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

run_bounded() {
    local limit="$1"
    local outfile="$2"
    shift 2
    local flag="${outfile}.timedout"

    rm -f "${flag}"
    "$@" >"${outfile}" 2>&1 &
    BOUNDED_PID=$!
    (
        sleep "${limit}"
        : > "${flag}"
        kill -TERM "${BOUNDED_PID}" 2>/dev/null
        sleep 2
        kill -KILL "${BOUNDED_PID}" 2>/dev/null
    ) &
    BOUNDED_WATCHDOG_PID=$!

    wait "${BOUNDED_PID}"
    RUN_RC=$?
    kill "${BOUNDED_WATCHDOG_PID}" 2>/dev/null
    wait "${BOUNDED_WATCHDOG_PID}" 2>/dev/null
    BOUNDED_PID=""
    BOUNDED_WATCHDOG_PID=""

    if [[ -f "${flag}" ]]; then
        RUN_TIMED_OUT=1
        rm -f "${flag}"
    else
        RUN_TIMED_OUT=0
    fi
    return 0
}

test_version() {
    local out rc

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    out="$("${BINARY}" version 2>&1)"
    rc=$?
    if (( rc != 0 )); then
        printf 'FAIL: version command exited %s: %s\n' "${rc}" "${out}" >&2
        return 1
    fi

    if [[ "${out}" != "ax version v${EXPECTED_VERSION} (API v1alpha1)" ]] && \
       [[ "${out}" != "ax version v${EXPECTED_VERSION#v} (API v1alpha1)" ]]; then
        printf 'FAIL: version mismatch: expected=<ax version v%s (API v1alpha1)> actual=<%s>\n' \
            "${EXPECTED_VERSION#v}" "${out}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${out}"
}

test_binaries() {
    local name

    for name in "${BINARY}" "${SERVER_BINARY}"; do
        if ! command -v "${name}" >/dev/null 2>&1; then
            printf 'FAIL: binary not found in PATH: %s\n' "${name}" >&2
            return 1
        fi
    done

    printf 'PASS: ax and ax-server binaries are installed\n'
}

test_server_rejects_invalid_runner_image() {
    local outfile="${WORK_DIR}/invalid-runner-image.log"
    local out

    run_bounded 10 "${outfile}" "${SERVER_BINARY}" --runner-volume-image=not-a-digest
    out="$(cat "${outfile}")"

    if (( RUN_TIMED_OUT )); then
        printf 'FAIL: ax-server did not reject invalid runner volume image within 10s: %s\n' \
            "${out}" >&2
        return 1
    fi
    if (( RUN_RC == 0 )); then
        printf 'FAIL: ax-server accepted an unpinned runner volume image: %s\n' "${out}" >&2
        return 1
    fi
    if [[ "${out}" != *"invalid runner volume image"* ]]; then
        printf 'FAIL: ax-server did not report invalid runner volume image (rc=%s): %s\n' \
            "${RUN_RC}" "${out}" >&2
        return 1
    fi

    printf 'PASS: ax-server rejects an unpinned runner volume image within 10s\n'
}

test_server_startup_contract() {
    local outfile="${WORK_DIR}/server-startup.log"
    local valid_image="ghcr.io/google/ax/ax-runner-volume@sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    local out

    run_bounded 15 "${outfile}" "${SERVER_BINARY}" \
        --addr=127.0.0.1:18080 \
        --metrics-addr=127.0.0.1:19090 \
        --store='postgres://ax@127.0.0.1:1/ax?sslmode=disable&connect_timeout=2' \
        --substrate-endpoint=127.0.0.1:1 \
        --substrate-plaintext \
        --router-url=http://127.0.0.1:18080 \
        --runner-volume-image="${valid_image}"
    out="$(cat "${outfile}")"

    if (( RUN_TIMED_OUT )); then
        printf 'FAIL: ax-server startup did not reach a bounded outcome within 15s: %s\n' \
            "${out}" >&2
        return 1
    fi
    if (( RUN_RC == 0 )); then
        printf 'FAIL: ax-server unexpectedly succeeded without PostgreSQL: %s\n' "${out}" >&2
        return 1
    fi
    if [[ "${out}" != *"starting ax-server"* ]]; then
        printf 'FAIL: ax-server did not log startup configuration (rc=%s): %s\n' \
            "${RUN_RC}" "${out}" >&2
        return 1
    fi
    if [[ "${out}" != *"opening store"* ]]; then
        printf 'FAIL: ax-server did not fail at PostgreSQL store initialization (rc=%s): %s\n' \
            "${RUN_RC}" "${out}" >&2
        return 1
    fi
    if [[ "${out}" != *"127.0.0.1:18080"* || "${out}" != *"ax@127.0.0.1:1/ax"* ]]; then
        printf 'FAIL: ax-server did not apply addr/store startup flags (rc=%s): %s\n' \
            "${RUN_RC}" "${out}" >&2
        return 1
    fi

    printf 'PASS: ax-server validates flags and reaches bounded store initialization\n'
}

test_context_list_and_switch() {
    local config out rc ax_home base_dir

    base_dir="${WORK_DIR}/context"
    mkdir -p "${base_dir}"
    config="${base_dir}/kubeconfig"
    ax_home="${base_dir}/ax-home"

    cat > "${config}" <<'EOF'
apiVersion: v1
kind: Config
current-context: ax-local
contexts:
  - name: ax-local
    context:
      cluster: kind-ax-local
      user: kind-ax-local
  - name: prod
    context:
      cluster: gke-prod
      user: gke-prod
EOF

    out="$(KUBECONFIG="${config}" AX_HOME="${ax_home}" KUBECONTEXT="" "${BINARY}" ctx 2>&1)"
    rc=$?
    if (( rc != 0 )); then
        printf 'FAIL: ax ctx list exited %s: %s\n' "${rc}" "${out}" >&2
        return 1
    fi
    if ! printf '%s\n' "${out}" | grep -qE '^CURRENT[[:space:]]+NAME[[:space:]]+CLUSTER[[:space:]]+AX TUNNEL$'; then
        printf 'FAIL: ax ctx list missing table header: %s\n' "${out}" >&2
        return 1
    fi
    if ! printf '%s\n' "${out}" | grep -qE '^\*[[:space:]]+ax-local[[:space:]]+kind-ax-local[[:space:]]+-[[:space:]]*$'; then
        printf 'FAIL: ax ctx list did not mark ax-local as current: %s\n' "${out}" >&2
        return 1
    fi
    if ! printf '%s\n' "${out}" | grep -qE '^[[:space:]]+prod[[:space:]]+gke-prod[[:space:]]+-[[:space:]]*$'; then
        printf 'FAIL: ax ctx list missing prod context row: %s\n' "${out}" >&2
        return 1
    fi

    out="$(KUBECONFIG="${config}" AX_HOME="${ax_home}" KUBECONTEXT="" "${BINARY}" ctx prod 2>&1)"
    rc=$?
    if (( rc != 0 )); then
        printf 'FAIL: ax ctx prod exited %s: %s\n' "${rc}" "${out}" >&2
        return 1
    fi
    if [[ "${out}" != 'Switched to context "prod".' ]]; then
        printf 'FAIL: unexpected switch output: <%s>\n' "${out}" >&2
        return 1
    fi

    out="$(KUBECONFIG="${config}" AX_HOME="${ax_home}" KUBECONTEXT="" "${BINARY}" ctx 2>&1)"
    rc=$?
    if (( rc != 0 )); then
        printf 'FAIL: ax ctx after switch exited %s: %s\n' "${rc}" "${out}" >&2
        return 1
    fi
    if ! printf '%s\n' "${out}" | grep -qE '^\*[[:space:]]+prod[[:space:]]+gke-prod[[:space:]]+-[[:space:]]*$'; then
        printf 'FAIL: ax ctx did not report prod as current after switch: %s\n' "${out}" >&2
        return 1
    fi
    if printf '%s\n' "${out}" | grep -qE '^\*[[:space:]]+ax-local[[:space:]]'; then
        printf 'FAIL: ax ctx still marks ax-local as current after switch: %s\n' "${out}" >&2
        return 1
    fi
    if ! grep -qE '^current-context:[[:space:]]*prod[[:space:]]*$' "${config}"; then
        printf 'FAIL: kubeconfig current-context was not updated to prod\n' >&2
        return 1
    fi

    printf 'PASS: ax ctx lists contexts and persists context switch\n'
}

main() {
    local failures=0

    WORK_DIR="$(mktemp -d)"
    if [[ -z "${WORK_DIR}" || ! -d "${WORK_DIR}" ]]; then
        printf 'FAIL: could not create temporary work directory\n' >&2
        return 1
    fi

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_binaries; then
        failures=$((failures + 1))
    fi
    if ! test_server_rejects_invalid_runner_image; then
        failures=$((failures + 1))
    fi
    if ! test_server_startup_contract; then
        failures=$((failures + 1))
    fi
    if ! test_context_list_and_switch; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
