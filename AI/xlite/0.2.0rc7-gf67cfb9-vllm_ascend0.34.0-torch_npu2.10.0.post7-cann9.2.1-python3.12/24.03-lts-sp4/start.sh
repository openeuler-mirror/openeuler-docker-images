#!/usr/bin/env bash
# xlite 镜像综合启动：vLLM serving + msboost 核隔离
# 容器内运行：
#   bash /workdir/msboost/start.sh            # 全流程：启动 vLLM -> 等待健康 -> 应用核隔离
#   bash /workdir/msboost/start.sh dry-run    # 只打印调度方案
#   bash /workdir/msboost/start.sh status     # 查看当前实际亲和信息
#   bash /workdir/msboost/start.sh verify     # taskset 逐进程核验绑定
#   bash /workdir/msboost/start.sh restore    # 恢复亲和性 / numa_balancing / irqbalance
# 镜像默认 CMD 即本脚本 up 子命令，docker run 直接进入全流程。
set -euo pipefail

MSBOOST_DIR="/workdir/msboost"
AFFINITY_PY="${MSBOOST_DIR}/affinity_vllm_tp8_4g.py"

# ---- 可配置项（环境变量覆盖） ----
# 默认强制 8 卡（ASCEND_RT_VISIBLE_DEVICES=0-7）；可外部覆盖 ASCEND_RT_VISIBLE_DEVICES 与 TP_SIZE
MODEL_PATH="${MODEL_PATH:-/data1/models/GLM-5.3-Flash-w8a8}"
PORT="${PORT:-8000}"
TP_SIZE="${TP_SIZE:-8}"
RUN_ID="${RUN_ID:-run_$(date +%Y%m%d_%H%M%S)}"
RESULT_DIR="${RESULT_DIR:-/workspace/bench_results/${RUN_ID}}"
HEALTH_TIMEOUT="${HEALTH_TIMEOUT:-1200}"
HEALTH_INTERVAL="${HEALTH_INTERVAL:-10}"
# 时分复用 sleep mode：默认开启（--enable-sleep-mode + VLLM_SERVER_DEV_MODE=1 暴露 /sleep /wake_up 端点），置 0 关闭
ENABLE_SLEEP_MODE="${ENABLE_SLEEP_MODE:-1}"

start_vllm() {
    mkdir -p "${RESULT_DIR}"

    export VLLM_USE_V2_MODEL_RUNNER=1
    export PYTORCH_NPU_ALLOC_CONF=expandable_segments:True,pin_memory_expandable_segments:True
    export HCCL_OP_EXPANSION_MODE=AIV
    export HCCL_BUFFSIZE=1024
    export VLLM_EXECUTE_MODEL_TIMEOUT_SECONDS=30000
    export HCCL_EXEC_TIMEOUT=3600
    export HCCL_CONNECT_TIMEOUT=1200
    export ASCEND_RT_VISIBLE_DEVICES="${ASCEND_RT_VISIBLE_DEVICES:-0,1,2,3,4,5,6,7}"
    export OMP_PROC_BIND=false
    export OMP_NUM_THREADS=10
    export PYTHONHASHSEED=0

    unset http_proxy https_proxy HTTP_PROXY HTTPS_PROXY ALL_PROXY all_proxy || true

    # 时分复用（sleep mode）：休眠时权重卸载到主机内存并释放 NPU 显存，唤醒后继续服务
    local -a sleep_mode_args=()
    if [ "${ENABLE_SLEEP_MODE}" = "1" ]; then
        export VLLM_SERVER_DEV_MODE=1
        sleep_mode_args+=(--enable-sleep-mode)
    fi

    # enforce-eager 与无投机解码：规避 xlite KDA cache 报错
    # xlite_graph_config.full_mode=true：xlite full 模式
    nohup vllm serve "${MODEL_PATH}" \
        --host 0.0.0.0 \
        --port "${PORT}" \
        --served-model-name glm \
        --data-parallel-size 1 \
        --tensor-parallel-size "${TP_SIZE}" \
        --enable-expert-parallel \
        --enforce-eager \
        --seed 1024 \
        --quantization ascend \
        --trust-remote-code \
        --max-model-len 81920 \
        --max-num-seqs 64 \
        --max-num-batched-tokens 8192 \
        --gpu-memory-utilization 0.92 \
        --kv-cache-dtype bfloat16 \
        --block-size 128 \
        --enable-chunked-prefill \
        --async-scheduling \
        "${sleep_mode_args[@]}" \
        --additional-config '{"xlite_graph_config":{"enabled":true,"full_mode":true}}' \
        --api-server-count 1 \
        > "${RESULT_DIR}/server.log" 2>&1 &
    echo $! > "${RESULT_DIR}/server.pid"
    echo "vLLM starting: pid=$(cat "${RESULT_DIR}/server.pid"), log=${RESULT_DIR}/server.log"
}

wait_healthy() {
    local waited=0
    until curl -sf "http://127.0.0.1:${PORT}/health" >/dev/null 2>&1; do
        if [ "${waited}" -ge "${HEALTH_TIMEOUT}" ]; then
            echo "vLLM not healthy after ${HEALTH_TIMEOUT}s, see ${RESULT_DIR}/server.log" >&2
            exit 1
        fi
        sleep "${HEALTH_INTERVAL}"
        waited=$((waited + HEALTH_INTERVAL))
    done
    echo "vLLM ready (${waited}s)"
}

apply_affinity() {
    # 亲和组表按 TP8 进程名硬编码，非 8 卡时跳过调度
    if [ "${TP_SIZE}" -ne 8 ]; then
        echo "TP_SIZE=${TP_SIZE} != 8, skip msboost affinity"
        return 0
    fi
    # -restore 默认取当前目录最早的备份文件，调度前清理旧备份
    rm -f "${MSBOOST_DIR}"/cpu_affinity_backup_*.json
    cd "${MSBOOST_DIR}"
    python3 "${AFFINITY_PY}" -r
    python3 "${AFFINITY_PY}" -p
}

verify_binding() {
    for p in $(pgrep -f '^VLLM::' || true); do
        echo "PID ${p}: $(taskset -pc "${p}" | sed 's/^[^:]*: //')"
    done
}

case "${1:-up}" in
    up)
        start_vllm
        wait_healthy
        apply_affinity
        echo "isolation started, result dir: ${RESULT_DIR}"
        ;;
    dry-run)
        cd "${MSBOOST_DIR}" && python3 "${AFFINITY_PY}" -d
        ;;
    status)
        cd "${MSBOOST_DIR}" && python3 "${AFFINITY_PY}" -p
        ;;
    verify)
        verify_binding
        ;;
    restore)
        cd "${MSBOOST_DIR}" && python3 "${AFFINITY_PY}" -restore
        ;;
    *)
        echo "usage: $0 [up|dry-run|status|verify|restore]" >&2
        exit 2
        ;;
esac
