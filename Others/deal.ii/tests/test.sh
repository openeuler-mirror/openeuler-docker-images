#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORK_DIR=""
BUILD_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

write_probe_project() {
    mkdir -p "${WORK_DIR}/src"

    cat > "${WORK_DIR}/src/CMakeLists.txt" <<'EOF'
set(TARGET "dealii_probe")
set(TARGET_SRC ${TARGET}.cc)

cmake_minimum_required(VERSION 3.13.4)

find_package(deal.II 9.8.0
  HINTS ${deal.II_DIR} ${DEAL_II_DIR} ../ ../../ $ENV{DEAL_II_DIR} /usr/local
  )
if(NOT ${deal.II_FOUND})
  message(FATAL_ERROR "Could not locate deal.II")
endif()

deal_ii_initialize_cached_variables()
project(${TARGET})
deal_ii_invoke_autopilot()
EOF

    cat > "${WORK_DIR}/src/dealii_probe.cc" <<'EOF'
#include <deal.II/base/config.h>
#include <deal.II/grid/tria.h>
#include <deal.II/grid/grid_generator.h>
#include <deal.II/grid/grid_out.h>

#include <cstdio>
#include <fstream>

int main(int argc, char **argv)
{
  std::printf("version=%s\n", DEAL_II_PACKAGE_VERSION);

  dealii::Triangulation<2> triangulation;
  dealii::GridGenerator::hyper_cube(triangulation);
  triangulation.refine_global(4);
  std::printf("cells=%u\n", triangulation.n_active_cells());

  if (argc > 1)
    {
      std::ofstream out(argv[1]);
      dealii::GridOut grid_out;
      grid_out.write_svg(triangulation, out);
      out.close();
      if (!out)
        {
          std::fprintf(stderr, "failed to write svg output\n");
          return 2;
        }
    }

  return 0;
}
EOF
}

build_probe() {
    local output rc

    if [[ -x "${BUILD_DIR}/dealii_probe" ]]; then
        return 0
    fi

    write_probe_project

    if output="$(cmake -S "${WORK_DIR}/src" -B "${BUILD_DIR}" \
        -DCMAKE_BUILD_TYPE=Release 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: cmake configure exited %s:\n%s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if output="$(cmake --build "${BUILD_DIR}" --target dealii_probe \
        -j"$(nproc)" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: cmake build exited %s:\n%s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -x "${BUILD_DIR}/dealii_probe" ]]; then
        printf 'FAIL: dealii_probe binary was not produced under %s\n' \
            "${BUILD_DIR}" >&2
        return 1
    fi

    return 0
}

test_version() {
    local output rc reported=""

    if ! build_probe; then
        return 1
    fi

    if output="$("${BUILD_DIR}/dealii_probe" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: dealii_probe exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    while IFS= read -r line; do
        case "${line}" in
            version=*) reported="${line#version=}" ;;
        esac
    done <<< "${output}"

    if [[ -z "${reported}" ]]; then
        printf 'FAIL: no version line in probe output: %s\n' "${output}" >&2
        return 1
    fi

    if [[ "${reported}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${reported}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${reported}"
}

test_core_function() {
    local output rc svg_file

    if ! build_probe; then
        return 1
    fi

    svg_file="${WORK_DIR}/grid.svg"

    if output="$("${BUILD_DIR}/dealii_probe" "${svg_file}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: dealii_probe exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != *"cells=256"* ]]; then
        printf 'FAIL: refined unit square did not report 256 active cells: %s\n' \
            "${output}" >&2
        return 1
    fi

    if [[ ! -s "${svg_file}" ]]; then
        printf 'FAIL: svg grid output missing or empty: %s\n' "${svg_file}" >&2
        return 1
    fi

    if ! grep -q '<svg' "${svg_file}"; then
        printf 'FAIL: svg grid output does not contain an svg element\n' >&2
        return 1
    fi

    printf 'PASS: deal.II triangulation refined to 256 cells and wrote svg grid\n'
}

main() {
    local failures=0

    WORK_DIR="$(mktemp -d)"
    BUILD_DIR="${WORK_DIR}/build"

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_core_function; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
