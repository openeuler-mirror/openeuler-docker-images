#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="flatc"
WORK_DIR=""

cleanup() {
    if [ -n "${WORK_DIR}" ] && [ -d "${WORK_DIR}" ]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    if output="$("${BINARY}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: flatc --version exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [ "${output}" != "flatc version ${EXPECTED_VERSION}" ]; then
        printf 'FAIL: version mismatch: expected=<flatc version %s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

test_codegen_roundtrip() {
    local output rc src lib expected

    WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/flatbuffers-test.XXXXXX")" || {
        printf 'FAIL: could not create temporary work directory\n' >&2
        return 1
    }

    cat > "${WORK_DIR}/monster.fbs" <<'EOF'
table Monster {
  name:string;
  health:int;
}

root_type Monster;
EOF

    if output="$(cd "${WORK_DIR}" && "${BINARY}" --cpp monster.fbs 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: flatc --cpp exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [ ! -s "${WORK_DIR}/monster_generated.h" ]; then
        printf 'FAIL: monster_generated.h was not generated\n' >&2
        return 1
    fi

    src="${WORK_DIR}/check.cpp"
    cat > "${src}" <<'EOF'
#include "monster_generated.h"
#include <cstdio>
#include <string>

int main() {
  flatbuffers::FlatBufferBuilder builder;
  auto monster = CreateMonsterDirect(builder, "Orc", 100);
  builder.Finish(monster);

  const Monster *read = GetMonster(builder.GetBufferPointer());
  if (!read || !read->name()) {
    std::printf("missing monster or name\n");
    return 1;
  }
  if (read->name()->str() != "Orc") {
    std::printf("name mismatch: %s\n", read->name()->c_str());
    return 2;
  }
  if (read->health() != 100) {
    std::printf("health mismatch: %d\n", read->health());
    return 3;
  }
  std::printf("ROUNDTRIP_OK name=%s health=%d\n",
              read->name()->c_str(), read->health());
  return 0;
}
EOF

    lib=""
    if [ -f /usr/local/lib/libflatbuffers.a ]; then
        lib=/usr/local/lib/libflatbuffers.a
    elif [ -f /usr/local/lib64/libflatbuffers.a ]; then
        lib=/usr/local/lib64/libflatbuffers.a
    else
        printf 'FAIL: libflatbuffers.a not found under /usr/local/lib or /usr/local/lib64\n' >&2
        return 1
    fi

    if output="$(cd "${WORK_DIR}" && g++ -I/usr/local/include -I"${WORK_DIR}" \
        "${src}" "${lib}" -o check 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: failed to compile against libflatbuffers: %s\n' "${output}" >&2
        return 1
    fi

    if output="$(cd "${WORK_DIR}" && ./check 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: generated code round-trip exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    expected="ROUNDTRIP_OK name=Orc health=100"
    if [ "${output}" != "${expected}" ]; then
        printf 'FAIL: round-trip output mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${output}" >&2
        return 1
    fi

    printf 'PASS: flatc code generation and C++ serialization round-trip\n'
    return 0
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_codegen_roundtrip; then
        failures=$((failures + 1))
    fi

    if [ "${failures}" -gt 0 ]; then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
    return 0
}

main "$@"
