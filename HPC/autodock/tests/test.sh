#!/bin/bash

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

# AutoDock Vina is compiled from the upstream tag checked out by the image
# Dockerfile.  src/main/main.cpp builds "AutoDock Vina " + VERSION from
# `git describe --tags` (build/makefile_common) and prints it before parsing
# flags.  The Dockerfile patches a tracked file (sed on
# build/linux/release/Makefile) before make, so the checkout is dirty and
# makefile_common maps that to a "-mod" suffix: at v1.2.7 the reported token
# is normally "v1.2.7-mod".  Strip the leading "v" and that build marker to
# obtain the semantic version, then require complete equality below.
VINA_BIN="vina"

# The Dockerfile clones the upstream tree to /autodock-vina and keeps it in
# the final image, so the official basic-docking inputs are available.
EXAMPLE_DIR="/autodock-vina/example/basic_docking/solution"
RECEPTOR="${EXAMPLE_DIR}/1iep_receptor.pdbqt"
LIGAND="${EXAMPLE_DIR}/1iep_ligand.pdbqt"
BOX_CONFIG="${EXAMPLE_DIR}/1iep_receptor.box.txt"

WORKDIR=""
RUN_PID=""

cleanup() {
    if [ -n "${RUN_PID}" ] && kill -0 "${RUN_PID}" 2>/dev/null; then
        kill "${RUN_PID}" 2>/dev/null
        wait "${RUN_PID}" 2>/dev/null
    fi
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local out line

    if ! command -v "${VINA_BIN}" >/dev/null 2>&1; then
        printf 'FAIL: %s not found in PATH\n' "${VINA_BIN}"
        return 1
    fi

    out="$("${VINA_BIN}" --version 2>&1 || true)"
    line="${out%%$'\n'*}"

    case "${line}" in
        "AutoDock Vina "*)
            out="${line#AutoDock Vina }"
            ;;
        *)
            printf 'FAIL: unexpected version output: %s\n' "${line}"
            return 1
            ;;
    esac

    out="${out#[vV]}"
    case "${out}" in
        *-mod) out="${out%-mod}" ;;
        *-dirty) out="${out%-dirty}" ;;
    esac

    if [ "${out}" = "${EXPECTED_VERSION}" ]; then
        printf 'PASS: exact AutoDock Vina version: %s\n' "${out}"
        return 0
    fi

    printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
        "${EXPECTED_VERSION}" "${out}"
    return 1
}

test_docking() {
    local log out_pdbqt rc count line affinity tag tool result rest

    if [ ! -f "${RECEPTOR}" ] || [ ! -f "${LIGAND}" ] || [ ! -f "${BOX_CONFIG}" ]; then
        printf 'FAIL: bundled docking inputs missing under %s\n' "${EXAMPLE_DIR}"
        return 1
    fi

    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/autodock-vina-test.XXXXXX")" || {
        printf 'FAIL: unable to create temporary directory\n'
        return 1
    }

    log="${WORKDIR}/vina.log"
    out_pdbqt="${WORKDIR}/docked.pdbqt"

    "${VINA_BIN}" \
        --receptor "${RECEPTOR}" \
        --ligand "${LIGAND}" \
        --config "${BOX_CONFIG}" \
        --exhaustiveness 1 \
        --cpu 1 \
        --seed 42 \
        --out "${out_pdbqt}" \
        >"${log}" 2>&1 &
    RUN_PID=$!

    # Vina has no wall-clock limit option, so bound the run by polling the
    # child process (no dependency on the external `timeout` binary).
    count=0
    while kill -0 "${RUN_PID}" 2>/dev/null; do
        if [ "${count}" -ge 180 ]; then
            kill "${RUN_PID}" 2>/dev/null
            wait "${RUN_PID}" 2>/dev/null
            RUN_PID=""
            printf 'FAIL: docking did not finish within 180 seconds\n'
            return 1
        fi
        sleep 1
        count=$((count + 1))
    done
    wait "${RUN_PID}"
    rc=$?
    RUN_PID=""

    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: vina docking exited %s\n' "${rc}"
        return 1
    fi

    if ! grep -q 'mode |   affinity | dist from best mode' "${log}"; then
        printf 'FAIL: docking results table not found in vina output\n'
        return 1
    fi

    if [ ! -s "${out_pdbqt}" ]; then
        printf 'FAIL: docking output PDBQT missing or empty\n'
        return 1
    fi

    if ! grep -q '^MODEL 1$' "${out_pdbqt}"; then
        printf 'FAIL: docking output PDBQT does not contain the first pose\n'
        return 1
    fi

    line="$(grep -m1 '^REMARK VINA RESULT:' "${out_pdbqt}" || true)"
    if [ -z "${line}" ]; then
        printf 'FAIL: docking output PDBQT lacks a Vina result remark\n'
        return 1
    fi

    read -r tag tool result affinity rest <<<"${line}"
    if ! printf '%s\n' "${affinity}" | grep -qE '^-[0-9]+(\.[0-9]+)?$'; then
        printf 'FAIL: best docking affinity is not a negative number: %s\n' "${affinity}"
        return 1
    fi

    printf 'PASS: docking written-pos read-back: best affinity %s kcal/mol\n' "${affinity}"
    return 0
}

main() {
    local failures=0

    test_version || failures=$((failures + 1))
    test_docking || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi

    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"
