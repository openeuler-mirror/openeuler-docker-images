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

test_version() {
    local output rc

    if ! command -v python3 >/dev/null 2>&1; then
        printf 'FAIL: python3 not found in runtime image\n' >&2
        return 1
    fi

    if output="$(python3 -c 'import vllm_omni; print(vllm_omni.__version__)' 2>"${WORK_DIR}/version.err")"; then
        :
    else
        rc=$?
        printf 'FAIL: importing vllm_omni exited %s: %s\n' "${rc}" "$(cat "${WORK_DIR}/version.err" 2>/dev/null)" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: vllm_omni reports exact version %s\n' "${output}"
}

test_serve_cli() {
    local output rc deploy_yaml model_dir flag

    if ! command -v vllm-omni >/dev/null 2>&1; then
        printf 'FAIL: vllm-omni CLI entrypoint not found\n' >&2
        return 1
    fi

    if output="$(vllm-omni serve --omni --help=all 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: vllm-omni serve --omni --help=all exited %s: %.2000s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    for flag in --omni --deploy-config --stage-overrides; do
        if [[ "${output}" != *"${flag}"* ]]; then
            printf 'FAIL: serve --help output missing option %s\n' "${flag}" >&2
            return 1
        fi
    done

    if ! deploy_yaml="$(python3 -c 'from pathlib import Path; import vllm_omni; print(Path(vllm_omni.__file__).resolve().parent / "deploy" / "qwen2_5_omni.yaml")' 2>"${WORK_DIR}/deploy-path.err")"; then
        printf 'FAIL: locating bundled deploy config failed: %s\n' "$(cat "${WORK_DIR}/deploy-path.err" 2>/dev/null)" >&2
        return 1
    fi
    if [[ ! -f "${deploy_yaml}" ]]; then
        printf 'FAIL: bundled deploy config missing: %s\n' "${deploy_yaml}" >&2
        return 1
    fi

    model_dir="${WORK_DIR}/cli-model"
    mkdir -p "${model_dir}" || {
        printf 'FAIL: could not create %s\n' "${model_dir}" >&2
        return 1
    }
    printf '{"model_type":"qwen2_5_omni"}\n' > "${model_dir}/config.json" || {
        printf 'FAIL: could not write model config in %s\n' "${model_dir}" >&2
        return 1
    }

    if output="$(vllm-omni serve "${model_dir}" --omni \
        --deploy-config "${deploy_yaml}" \
        --stage-overrides '{"0": {"enforce_eager": false}}' \
        --help 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: vllm-omni serve option parsing exited %s: %.2000s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    printf 'PASS: vllm-omni serve --omni CLI parses deploy options\n'
}

test_deploy_config() {
    local output rc

    if output="$(python3 - <<'PY'
from pathlib import Path

import vllm_omni
from vllm_omni.config import load_deploy_config

deploy_path = Path(vllm_omni.__file__).resolve().parent / "deploy" / "qwen2_5_omni.yaml"
if not deploy_path.is_file():
    raise SystemExit(f"bundled deploy config missing: {deploy_path}")

cfg = load_deploy_config(deploy_path)
if cfg.async_chunk is not False:
    raise SystemExit(f"unexpected async_chunk: {cfg.async_chunk!r}")
stage_ids = [stage.stage_id for stage in cfg.stages]
if stage_ids != [0, 1, 2]:
    raise SystemExit(f"unexpected stage ids: {stage_ids!r}")
by_id = {stage.stage_id: stage for stage in cfg.stages}
if by_id[0].enforce_eager is not True:
    raise SystemExit(f"stage 0 enforce_eager: {by_id[0].enforce_eager!r}")
if by_id[1].enforce_eager is not False:
    raise SystemExit(f"stage 1 enforce_eager: {by_id[1].enforce_eager!r}")
if by_id[0].max_num_batched_tokens != 32768:
    raise SystemExit(
        f"stage 0 max_num_batched_tokens: {by_id[0].max_num_batched_tokens!r}"
    )
print("stages=" + ",".join(str(stage_id) for stage_id in stage_ids))
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: loading bundled deploy config exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "stages=0,1,2" ]]; then
        printf 'FAIL: unexpected deploy config result: <%s>\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: bundled Qwen2.5-Omni deploy config loads stages 0,1,2\n'
}

test_serve_deploy_resolution() {
    local output rc deploy_yaml model_dir

    if ! deploy_yaml="$(python3 -c 'from pathlib import Path; import vllm_omni; print(Path(vllm_omni.__file__).resolve().parent / "deploy" / "qwen2_5_omni.yaml")' 2>"${WORK_DIR}/deploy-path.err")"; then
        printf 'FAIL: locating bundled deploy config failed: %s\n' "$(cat "${WORK_DIR}/deploy-path.err" 2>/dev/null)" >&2
        return 1
    fi
    if [[ ! -f "${deploy_yaml}" ]]; then
        printf 'FAIL: bundled deploy config missing: %s\n' "${deploy_yaml}" >&2
        return 1
    fi

    model_dir="${WORK_DIR}/resolve-model"
    mkdir -p "${model_dir}" || {
        printf 'FAIL: could not create %s\n' "${model_dir}" >&2
        return 1
    }

    if output="$(python3 - "${deploy_yaml}" "${model_dir}" <<'PY'
import json
import sys
from pathlib import Path

from vllm_omni.config.resolver import resolve_omni_config
from vllm_omni.entrypoints.utils import prepare_stage_config_inputs

deploy_path = Path(sys.argv[1])
model_dir = Path(sys.argv[2])
(model_dir / "config.json").write_text(
    json.dumps(
        {
            "model_type": "qwen2_5_omni",
            "architectures": ["Qwen2_5OmniForConditionalGeneration"],
        }
    ),
    encoding="utf-8",
)

kwargs = {
    "deploy_config": str(deploy_path),
    "stage_overrides": {
        "0": {"enforce_eager": False},
        "1": {"gpu_memory_utilization": 0.55},
    },
    "trust_remote_code": False,
}
inputs = prepare_stage_config_inputs(
    str(model_dir),
    kwargs,
    trust_remote_code=False,
)
resolved = resolve_omni_config(
    inputs.model,
    trust_remote_code=inputs.trust_remote_code,
    cli_overrides=inputs.kwargs,
    deploy_config_path=inputs.deploy_config_path,
    stage_overrides=inputs.stage_overrides,
    strategy_config_path=inputs.strategy_config_path,
)

by_id = {stage.stage_id: stage for stage in resolved.stage_configs}
if sorted(by_id) != [0, 1, 2]:
    raise SystemExit(f"unexpected stage ids: {sorted(by_id)}")
if by_id[0].model_config.enforce_eager is not False:
    raise SystemExit(
        "stage 0 enforce_eager override not applied: "
        f"{by_id[0].model_config.enforce_eager!r}"
    )
if by_id[1].model_config.enforce_eager is not False:
    raise SystemExit(
        f"stage 1 enforce_eager: {by_id[1].model_config.enforce_eager!r}"
    )
if by_id[1].cache_config.gpu_memory_utilization != 0.55:
    raise SystemExit(
        "stage 1 gpu_memory_utilization override not applied: "
        f"{by_id[1].cache_config.gpu_memory_utilization!r}"
    )
if by_id[0].scheduler_config.max_num_batched_tokens != 32768:
    raise SystemExit(
        "stage 0 max_num_batched_tokens: "
        f"{by_id[0].scheduler_config.max_num_batched_tokens!r}"
    )
print("resolved=0,1,2")
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: serve deploy-config resolution exited %s: %.2000s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "resolved=0,1,2" ]]; then
        printf 'FAIL: unexpected resolved stages: <%s>\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: serve deploy-config resolution applies stage overrides\n'
}

test_runtime_serving_stack() {
    local output rc

    if output="$(python3 - <<'PY'
import asyncio
import importlib
from types import SimpleNamespace

api_server = importlib.import_module("vllm_omni.entrypoints.openai.api_server")
if not callable(getattr(api_server, "omni_run_server", None)):
    raise SystemExit("omni_run_server missing")

health_routes = [
    route
    for route in api_server.router.routes
    if getattr(route, "path", None) == "/health"
]
if not health_routes:
    raise SystemExit("/health route missing")
methods = getattr(health_routes[0], "methods", set()) or set()
if "GET" not in methods:
    raise SystemExit(f"/health route does not accept GET: {sorted(methods)}")


class _HealthyEngine:
    async def check_health(self):
        return None


fake_request = SimpleNamespace(
    app=SimpleNamespace(state=SimpleNamespace(engine_client=_HealthyEngine()))
)
response = asyncio.run(api_server.health(fake_request))
if response.status_code != 200:
    raise SystemExit(f"/health returned {response.status_code}")
if b'"healthy"' not in response.body:
    raise SystemExit(f"/health body: {response.body!r}")

from vllm.entrypoints.openai.api_server import build_app
from vllm_omni.entrypoints.cli.serve import OmniServeCommand

if not callable(build_app):
    raise SystemExit("vllm build_app missing")
if getattr(OmniServeCommand, "name", None) != "serve":
    raise SystemExit("OmniServeCommand name mismatch")
print("serving-stack-ok")
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: runtime serving stack check exited %s: %.2000s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "serving-stack-ok" ]]; then
        printf 'FAIL: unexpected serving stack result: <%s>\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: runtime serving imports and /health handler work\n'
}

test_runtime_dependencies() {
    local tool output rc

    for tool in ffmpeg espeak-ng; do
        if ! command -v "${tool}" >/dev/null 2>&1; then
            printf 'FAIL: runtime dependency not found: %s\n' "${tool}" >&2
            return 1
        fi
    done

    if output="$(ffmpeg -version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: ffmpeg -version exited %s: %.500s\n' "${rc}" "${output}" >&2
        return 1
    fi
    if [[ "${output}" != ffmpeg\ version* ]]; then
        printf 'FAIL: unexpected ffmpeg -version output: %.200s\n' "${output}" >&2
        return 1
    fi

    if output="$(espeak-ng --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: espeak-ng --version exited %s: %.500s\n' "${rc}" "${output}" >&2
        return 1
    fi
    if [[ -z "${output}" ]]; then
        printf 'FAIL: espeak-ng --version produced no output\n' >&2
        return 1
    fi

    printf 'PASS: runtime media dependencies execute (ffmpeg, espeak-ng)\n'
}

main() {
    local failures=0

    WORK_DIR="$(mktemp -d)" || {
        printf 'FAIL: mktemp failed\n' >&2
        return 1
    }

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_serve_cli; then
        failures=$((failures + 1))
    fi
    if ! test_deploy_config; then
        failures=$((failures + 1))
    fi
    if ! test_serve_deploy_resolution; then
        failures=$((failures + 1))
    fi
    if ! test_runtime_serving_stack; then
        failures=$((failures + 1))
    fi
    if ! test_runtime_dependencies; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
    return 0
}

main "$@"
