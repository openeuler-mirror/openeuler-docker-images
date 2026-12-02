#!/bin/bash
#
# KunpengTest functional test for the openEuler rocksdb image.
#
# The image ships the RocksDB C++ library (headers under /usr/local/include and
# shared library under /usr/local/lib) plus the bundled db_bench binary at
# /usr/local/bin/db_bench. CI executes this file inside the image with
# --entrypoint bash, therefore nothing is started automatically and the tests
# below invoke the shipped tools themselves.
#
# Version evidence: db_bench prints the compiled library version at startup
# ("RocksDB: version X.Y.Z", see tools/db_bench_tool.cc PrintEnvironment and
# util/build_version.cc.in GetRocksVersionAsString). The parsed value is
# compared exactly with EXPECTED_VERSION (missing patch component normalised
# to .0, which matches upstream tags such as v11.12 -> 11.12.0).

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

DB_BENCH="/usr/local/bin/db_bench"
export LD_LIBRARY_PATH="/usr/local/lib${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}"
WORKDIR=""

cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

# Normalise a version like "v11.13.2" / "11.12" to "MAJOR.MINOR.PATCH".
canonical_ver() {
    local v="$1"
    v="${v#v}"
    v="${v#V}"
    if [[ "${v}" =~ ^([0-9]+)\.([0-9]+)(\.([0-9]+))? ]]; then
        printf '%s.%s.%s' "${BASH_REMATCH[1]}" "${BASH_REMATCH[2]}" "${BASH_REMATCH[4]:-0}"
        return 0
    fi
    return 1
}

# Run "$@" in the background writing combined output to <outfile>, and kill it
# once <limit> seconds have elapsed. Avoids relying on a `timeout` binary.
run_bounded() {
    local limit="$1"
    local outfile="$2"
    shift 2
    "$@" >"${outfile}" 2>&1 &
    local pid=$!
    local i=0
    while kill -0 "${pid}" 2>/dev/null; do
        if [ "${i}" -ge "${limit}" ]; then
            kill "${pid}" 2>/dev/null
            wait "${pid}" 2>/dev/null
            return 124
        fi
        sleep 1
        i=$((i + 1))
    done
    wait "${pid}"
}

test_version() {
    local log="${WORKDIR}/db_bench_version.log"
    local dbpath="${WORKDIR}/db_version"
    local rc=0 ver exp exp_full ver_full

    if [ ! -x "${DB_BENCH}" ]; then
        printf 'FAIL: bundled db_bench not found at %s\n' "${DB_BENCH}"
        return 1
    fi

    run_bounded 60 "${log}" "${DB_BENCH}" \
        --benchmarks=fillseq --num=100 --value_size=100 --db="${dbpath}" || rc=$?

    ver="$(sed -n 's/.*RocksDB:[[:space:]]*version[[:space:]]*\([0-9][0-9.]*\).*/\1/p' "${log}" 2>/dev/null | head -n 1)"

    if [ -z "${ver}" ]; then
        printf 'FAIL: db_bench did not report a RocksDB version (exit=%s)\n' "${rc}"
        return 1
    fi

    exp="${EXPECTED_VERSION}"
    exp_full="$(canonical_ver "${exp}")" || exp_full="${exp}"
    ver_full="$(canonical_ver "${ver}")" || ver_full="${ver}"

    if [ "${ver}" = "${exp}" ] || [ "${ver_full}" = "${exp_full}" ]; then
        printf 'PASS: db_bench reports RocksDB version %s (expected %s)\n' "${ver}" "${exp}"
        return 0
    fi

    printf 'FAIL: expected RocksDB version %s, db_bench reported %s\n' "${exp}" "${ver}"
    return 1
}

test_core_kv() {
    local src="${WORKDIR}/rocksdb_kv.cpp"
    local bin="${WORKDIR}/rocksdb_kv"
    local dbpath="${WORKDIR}/db_core"
    local compile_log="${WORKDIR}/compile.log"
    local run_log="${WORKDIR}/run.log"
    local out rc=0

    cat >"${src}" <<'CPP'
#include <rocksdb/db.h>
#include <rocksdb/options.h>
#include <iostream>
#include <string>

int main(int argc, char** argv) {
    if (argc < 2) {
        std::cerr << "usage: rocksdb_kv <db_path>" << std::endl;
        return 2;
    }
    const std::string path = argv[1];
    const std::string key = "kunpeng-key";
    const std::string value = "kunpeng-value-42";

    rocksdb::Options options;
    options.create_if_missing = true;

    rocksdb::DB* db = nullptr;
    rocksdb::Status s = rocksdb::DB::Open(options, path, &db);
    if (!s.ok()) {
        std::cerr << "open failed: " << s.ToString() << std::endl;
        return 3;
    }
    s = db->Put(rocksdb::WriteOptions(), key, value);
    if (!s.ok()) {
        std::cerr << "put failed: " << s.ToString() << std::endl;
        delete db;
        return 4;
    }
    rocksdb::FlushOptions flush_options;
    flush_options.wait = true;
    s = db->Flush(flush_options);
    if (!s.ok()) {
        std::cerr << "flush failed: " << s.ToString() << std::endl;
        delete db;
        return 5;
    }
    delete db;
    db = nullptr;

    s = rocksdb::DB::Open(options, path, &db);
    if (!s.ok()) {
        std::cerr << "reopen failed: " << s.ToString() << std::endl;
        return 6;
    }
    std::string got;
    s = db->Get(rocksdb::ReadOptions(), key, &got);
    if (!s.ok()) {
        std::cerr << "get failed: " << s.ToString() << std::endl;
        delete db;
        return 7;
    }
    delete db;

    std::cout << "KV_RESULT=" << got << std::endl;
    return got == value ? 0 : 8;
}
CPP

    if ! g++ -std=c++17 -O2 "${src}" -o "${bin}" \
        -I/usr/local/include -L/usr/local/lib \
        -lrocksdb -lsnappy -lzstd -lz -lpthread -ldl -lrt >"${compile_log}" 2>&1; then
        printf 'FAIL: could not compile against installed RocksDB library: %s\n' \
            "$(tail -n 3 "${compile_log}" 2>/dev/null | tr '\n' ' ' | cut -c1-300)"
        return 1
    fi

    run_bounded 60 "${run_log}" "${bin}" "${dbpath}" || rc=$?

    out="$(sed -n 's/^KV_RESULT=//p' "${run_log}" 2>/dev/null | head -n 1)"

    if [ "${rc}" -eq 0 ] && [ "${out}" = "kunpeng-value-42" ]; then
        printf 'PASS: RocksDB Put/Flush/reopen/Get returned the stored value\n'
        return 0
    fi

    printf 'FAIL: RocksDB KV round-trip failed (exit=%s result=%s)\n' \
        "${rc}" "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-200)"
    return 1
}

main() {
    local failures=0

    WORKDIR="$(mktemp -d)" || {
        printf 'FATAL: could not create temporary workspace\n'
        return 1
    }

    test_version || failures=$((failures + 1))
    test_core_kv || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"
