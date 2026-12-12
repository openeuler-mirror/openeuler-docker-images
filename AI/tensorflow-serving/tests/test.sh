#!/bin/bash
# KunpengTest functional test for tensorflow-serving.
#
# CI executes this file inside the image under test with --entrypoint bash and
# the script directory mounted read-only at /tmp/eptest. Injected env vars:
# EXPECTED_VERSION (image version dir name), DOCKER_NAMESPACE, DOCKER_PACKAGE,
# DOCKER_TAG, DOCKER_IMAGE.
#
# Cases:
#   1. tensorflow_model_server --version reports exactly ${EXPECTED_VERSION}.
#   2. the server loads a SavedModel and serves it over gRPC 8500 and REST 8501.
#
# The server only opens its ports after the first servable version becomes
# available, so case 2 unpacks a tiny SavedModel (y = x + 0.5, version 1) from
# the base64 blob below into a scratch model directory.

set -u

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

APP_NAME="tensorflow-serving"
BINARY="${TF_SERVING_BINARY:-/usr/local/bin/tensorflow_model_server}"
GRPC_PORT="${TF_SERVING_GRPC_PORT:-8500}"
REST_PORT="${TF_SERVING_REST_PORT:-8501}"
BASE_PATH="${MODEL_BASE_PATH:-/models}"
MODEL_NAME="${MODEL_NAME:-model}"
STAGING_DIR=""
SERVER_PID=""

MODEL_ARCHIVE_BASE64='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'

cleanup() {
    if [ -n "${SERVER_PID}" ]; then
        kill "${SERVER_PID}" 2>/dev/null || true
        wait "${SERVER_PID}" 2>/dev/null || true
    fi
    if [ -n "${STAGING_DIR}" ] && [ -d "${STAGING_DIR}" ]; then
        rm -rf "${STAGING_DIR}"
    fi
}
trap cleanup EXIT

fail() {
    printf 'FAIL: %s\n' "$*" >&2
    return 1
}

app_version_output() {
    "${BINARY}" --version 2>&1
}

test_version() {
    local out line reported

    if [ ! -x "${BINARY}" ]; then
        fail "model server binary not found: ${BINARY}"
        return 1
    fi

    if ! out="$(app_version_output)"; then
        fail "version command failed: $(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-300)"
        return 1
    fi

    line="$(printf '%s\n' "${out}" | grep -m1 '^TensorFlow ModelServer: ' || true)"
    if [ -z "${line}" ]; then
        fail "no 'TensorFlow ModelServer:' line in version output: $(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-300)"
        return 1
    fi

    # The public deb is built from the release tag without trimming the
    # "+dev.sha.<revision>" build metadata, and a source build can report a
    # "-dev" suffix, so compare MAJOR.MINOR.PATCH only.
    if [[ "${line}" =~ ^TensorFlow\ ModelServer:\ ([0-9]+\.[0-9]+\.[0-9]+)([+.-][0-9A-Za-z_.+-]+)?$ ]]; then
        reported="${BASH_REMATCH[1]}"
    else
        fail "unexpected model server version format: '${line}'"
        return 1
    fi

    if [ "${reported}" != "${EXPECTED_VERSION}" ]; then
        fail "version mismatch: expected=<${EXPECTED_VERSION}> actual=<${reported}> full=<${line}>"
        return 1
    fi

    printf 'PASS: %s reports version %s\n' "${APP_NAME}" "${reported}"
}

unpack_model() {
    local model_dir="$1"

    mkdir -p "${model_dir}/1" || return 1
    if ! printf '%s' "${MODEL_ARCHIVE_BASE64}" | base64 -d >"${model_dir}/model.tar.gz"; then
        fail "failed to decode the embedded SavedModel archive"
        return 1
    fi
    if ! tar -xzf "${model_dir}/model.tar.gz" --strip-components=1 -C "${model_dir}/1"; then
        fail "failed to extract the embedded SavedModel archive"
        return 1
    fi
    rm -f "${model_dir}/model.tar.gz"
    if [ ! -f "${model_dir}/1/saved_model.pb" ]; then
        fail "embedded SavedModel is incomplete: ${model_dir}/1/saved_model.pb is missing"
        return 1
    fi
    printf 'PASS: unpacked the test SavedModel into %s\n' "${model_dir}"
}

rest_get() {
    curl -s --max-time 5 "http://127.0.0.1:${REST_PORT}$1"
}

test_serving() {
    local model_dir="${STAGING_DIR}/model" i=0 body="" response=""

    if ! unpack_model "${model_dir}"; then
        return 1
    fi

    "${BINARY}" \
        --port="${GRPC_PORT}" \
        --rest_api_port="${REST_PORT}" \
        --model_name="${MODEL_NAME}" \
        --model_base_path="${model_dir}" >"${STAGING_DIR}/server.log" 2>&1 &
    SERVER_PID=$!

    while [ "${i}" -lt 120 ]; do
        if ! kill -0 "${SERVER_PID}" 2>/dev/null; then
            fail "model server exited during startup: $(tail -n 20 "${STAGING_DIR}/server.log" | tr '\n' ' ' | cut -c1-500)"
            return 1
        fi
        body="$(rest_get "/v1/models/${MODEL_NAME}" || true)"
        case "${body}" in
            *AVAILABLE*) break ;;
        esac
        i=$((i + 1))
        sleep 1
    done

    if [ "${i}" -ge 120 ]; then
        fail "model did not become AVAILABLE within 120s: $(tail -n 20 "${STAGING_DIR}/server.log" | tr '\n' ' ' | cut -c1-500)"
        return 1
    fi
    printf 'PASS: gRPC %s and REST %s serve model %s\n' \
        "${GRPC_PORT}" "${REST_PORT}" "${MODEL_NAME}"

    # The test SavedModel computes y = 0.5 * x + 3 for the "serving_default"
    # signature, so [1.0, 2.0, 5.0] must come back as [3.5, 4.0, 5.5].
    response="$(curl -s --max-time 10 -X POST \
        -H 'Content-Type: application/json' \
        -d '{"instances": [[1.0, 2.0, 5.0]]}' \
        "http://127.0.0.1:${REST_PORT}/v1/models/${MODEL_NAME}:predict" || true)"
    case "${response}" in
        *'"predictions"'*3.5*5.5*)
            printf 'PASS: predict returns %s\n' "$(printf '%s' "${response}" | tr '\n' ' ')"
            return 0
            ;;
    esac

    fail "unexpected predict response: $(printf '%s' "${response}" | tr '\n' ' ' | cut -c1-300)"
    return 1
}

main() {
    local failures=0

    STAGING_DIR="$(mktemp -d "${TMPDIR:-/tmp}/tensorflow-serving-test.XXXXXX")" || {
        printf 'FAIL: cannot create a staging directory\n' >&2
        return 1
    }

    test_version || failures=$((failures + 1))
    test_serving || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"
