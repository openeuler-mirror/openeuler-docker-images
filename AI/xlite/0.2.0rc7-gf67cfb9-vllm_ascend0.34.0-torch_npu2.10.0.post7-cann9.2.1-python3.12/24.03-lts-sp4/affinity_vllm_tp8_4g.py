"""vLLM TP8/DP1/EP8 host-side affinity example with four TP groups.

Group layout (stock vLLM process names for DP=1, TP=8, EP enabled):

    group 0: EngineCore + Worker_TP0_EP0 + Worker_TP1_EP1
    group 1: Worker_TP2_EP2 + Worker_TP3_EP3
    group 2: Worker_TP4_EP4 + Worker_TP5_EP5
    group 3: Worker_TP6_EP6 + Worker_TP7_EP7

This keeps TP=8 (the safest model-parallel layout for a single 8-NPU node)
while giving the scheduler four groups to spread over four NUMA nodes.
It intentionally does not use NPU topology affinity.
"""

import argparse

import affinity_sched as affinity
from affinity_sched import utils
from affinity_sched.engine import AffinityEngine, affinity_engine

TP_SIZE = 8
GROUP_COUNT = 4
WORKERS_PER_GROUP = TP_SIZE // GROUP_COUNT
ENGINE_PROCESS = "VLLM::EngineCore"


def get_worker_process_name(tp: int) -> str:
    return f"VLLM::Worker_TP{tp}_EP{tp}"


def add_affinity_tasks() -> None:
    for group_index in range(GROUP_COUNT):
        group_id = affinity.group_create(name=f"tp8-group-{group_index}")

        # EngineCore 放在 group0，和 TP0/TP1 一起
        if group_index == 0:
            affinity.group_add_process(
                group_id=group_id,
                process_name=ENGINE_PROCESS,
            )

        first_tp = group_index * WORKERS_PER_GROUP
        for tp in range(first_tp, first_tp + WORKERS_PER_GROUP):
            affinity.group_add_process(
                group_id=group_id,
                process_name=get_worker_process_name(tp),
                parent_name=ENGINE_PROCESS,
            )


def cmd_run(dry_run: bool = False, drop_caches_first: bool = False) -> None:
    try:
        add_affinity_tasks()

        # A2 支持 host 侧 CPU/NUMA 调度，但通用入口会先做 A3/A5 检查。
        # 这里只绕过平台检查，不启用 NPU 拓扑亲和。
        if utils.get_ascend_device_type() == utils.AscendDeviceType.A2:
            AffinityEngine._check_device = lambda self: None

        # "auto" 只认识 A3/A5，A2 上显式使用 cluster 策略。
        affinity.set_schedule_strategy("cluster")
        affinity.set_drop_caches(drop_caches_first and not dry_run)
        affinity.run_affinity(dry_run=dry_run)

    except Exception as e:
        print(f"run affinity schedule failed, {e}")


def cmd_print() -> None:
    try:
        affinity_engine.domain.build_affinity_domain()
        add_affinity_tasks()
        affinity.print_affinity()
    except Exception as e:
        print(f"print current affinity info failed, {e}")


def cmd_restore() -> None:
    try:
        affinity_engine.domain.build_affinity_domain()
        affinity.restore_affinity()
    except Exception as e:
        print(f"restore affinity failed, {e}")


def main(args: argparse.Namespace) -> None:
    if args.run:
        cmd_run(drop_caches_first=args.drop_caches)
    elif args.dry_run:
        cmd_run(dry_run=True)
    elif args.print:
        cmd_print()
    elif args.restore:
        cmd_restore()
    else:
        print("Not found command to execute!")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(
        prog="vLLM TP8 four-group affinity example",
        description="vLLM TP8/DP1/EP8 host-side affinity scheduling with four TP groups",
        epilog="使用示例: python affinity_vllm_tp8_4g.py -r",
    )
    parser.add_argument("-r", "--run", action="store_true", help="运行亲和调度")
    parser.add_argument("-d", "--dry-run", action="store_true", help="试运行亲和调度，仅做方案决策，不做方案执行")
    parser.add_argument("-p", "--print", action="store_true", help="打印亲和组进程/线程当前实际的亲和信息")
    parser.add_argument("-restore", "--restore", action="store_true", help="恢复进程和线程亲和性到调度前状态")
    parser.add_argument(
        "--drop-caches",
        action="store_true",
        help="在执行亲和调度前清理页缓存",
    )
    parsed_args = parser.parse_args()
    main(parsed_args)