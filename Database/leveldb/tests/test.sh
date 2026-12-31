#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORK_DIR=""

cleanup() {
    if [ -n "${WORK_DIR}" ] && [ -d "${WORK_DIR}" ]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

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
    local src="${WORK_DIR}/leveldb_version.cpp"
    local bin="${WORK_DIR}/leveldb_version"
    local compile_log="${WORK_DIR}/version_compile.log"
    local run_log="${WORK_DIR}/version_run.log"
    local rc=0 ver

    cat >"${src}" <<'CPP'
#include <iostream>
#include "leveldb/db.h"

int main() {
    std::cout << "LEVELDB_VERSION="
              << leveldb::kMajorVersion << "." << leveldb::kMinorVersion
              << std::endl;
    return 0;
}
CPP

    if ! g++ -std=c++11 -O2 "${src}" -o "${bin}" \
        -lleveldb -lpthread >"${compile_log}" 2>&1; then
        printf 'FAIL: could not compile LevelDB version probe: %s\n' \
            "$(tail -n 3 "${compile_log}" 2>/dev/null | tr '\n' ' ' | cut -c1-300)"
        return 1
    fi

    run_bounded 30 "${run_log}" "${bin}" || rc=$?
    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: LevelDB version probe exited %s: %s\n' \
            "${rc}" "$(tail -n 3 "${run_log}" 2>/dev/null | tr '\n' ' ' | cut -c1-300)"
        return 1
    fi

    ver="$(sed -n 's/^LEVELDB_VERSION=//p' "${run_log}" 2>/dev/null | head -n 1)"
    if [ -z "${ver}" ]; then
        printf 'FAIL: installed LevelDB headers did not report a version\n'
        return 1
    fi

    if [ "${ver}" != "${EXPECTED_VERSION}" ]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${ver}"
        return 1
    fi

    printf 'PASS: exact LevelDB version: %s\n' "${ver}"
}

test_core_kv() {
    local src="${WORK_DIR}/leveldb_core.cpp"
    local bin="${WORK_DIR}/leveldb_core"
    local dbpath="${WORK_DIR}/db_core"
    local compile_log="${WORK_DIR}/core_compile.log"
    local run_log="${WORK_DIR}/core_run.log"
    local rc=0 got iter del reopen

    cat >"${src}" <<'CPP'
#include <iostream>
#include <string>
#include "leveldb/db.h"
#include "leveldb/iterator.h"

static int fail(const std::string& msg) {
    std::cerr << "ERROR: " << msg << std::endl;
    return 1;
}

int main(int argc, char** argv) {
    if (argc < 2) return fail("missing db path");
    const std::string path = argv[1];

    leveldb::Options options;
    options.create_if_missing = true;

    leveldb::DB* db = nullptr;
    leveldb::Status s = leveldb::DB::Open(options, path, &db);
    if (!s.ok()) return fail("open failed: " + s.ToString());

    leveldb::WriteOptions wopt;
    wopt.sync = true;
    const char* keys[] = {"delta", "alpha", "gamma", "beta"};
    const char* vals[] = {"4", "1", "3", "2"};
    for (int i = 0; i < 4; ++i) {
        s = db->Put(wopt, keys[i], vals[i]);
        if (!s.ok()) {
            delete db;
            return fail("put failed: " + s.ToString());
        }
    }

    std::string value;
    s = db->Get(leveldb::ReadOptions(), "gamma", &value);
    if (!s.ok() || value != "3") {
        delete db;
        return fail("get gamma failed: " + s.ToString());
    }
    std::cout << "VERIFY_GET=" << value << std::endl;

    s = db->Get(leveldb::ReadOptions(), "missing", &value);
    if (!s.IsNotFound()) {
        delete db;
        return fail("missing key did not return NotFound");
    }

    std::string order;
    leveldb::Iterator* it = db->NewIterator(leveldb::ReadOptions());
    for (it->SeekToFirst(); it->Valid(); it->Next()) {
        if (!order.empty()) order += ",";
        order += it->key().ToString();
        order += ":";
        order += it->value().ToString();
    }
    if (!it->status().ok()) {
        const std::string err = it->status().ToString();
        delete it;
        delete db;
        return fail("iterator failed: " + err);
    }
    delete it;
    if (order != "alpha:1,beta:2,delta:4,gamma:3") {
        delete db;
        return fail("iteration order mismatch: " + order);
    }
    std::cout << "VERIFY_ITER=" << order << std::endl;

    s = db->Delete(wopt, "beta");
    if (!s.ok()) {
        delete db;
        return fail("delete failed: " + s.ToString());
    }
    s = db->Get(leveldb::ReadOptions(), "beta", &value);
    if (!s.IsNotFound()) {
        delete db;
        return fail("deleted key still present");
    }
    std::cout << "VERIFY_DELETE=NOT_FOUND" << std::endl;

    delete db;
    db = nullptr;

    options.create_if_missing = false;
    s = leveldb::DB::Open(options, path, &db);
    if (!s.ok()) return fail("reopen failed: " + s.ToString());

    s = db->Get(leveldb::ReadOptions(), "alpha", &value);
    if (!s.ok() || value != "1") {
        delete db;
        return fail("reopen get alpha failed");
    }
    s = db->Get(leveldb::ReadOptions(), "gamma", &value);
    if (!s.ok() || value != "3") {
        delete db;
        return fail("reopen get gamma failed");
    }
    s = db->Get(leveldb::ReadOptions(), "beta", &value);
    if (!s.IsNotFound()) {
        delete db;
        return fail("deleted key reappeared after reopen");
    }

    std::string reopen_order;
    it = db->NewIterator(leveldb::ReadOptions());
    for (it->SeekToFirst(); it->Valid(); it->Next()) {
        if (!reopen_order.empty()) reopen_order += ",";
        reopen_order += it->key().ToString();
    }
    if (!it->status().ok()) {
        const std::string err = it->status().ToString();
        delete it;
        delete db;
        return fail("reopen iterator failed: " + err);
    }
    delete it;
    delete db;

    if (reopen_order != "alpha,delta,gamma") {
        return fail("reopen iteration mismatch: " + reopen_order);
    }
    std::cout << "VERIFY_REOPEN=" << reopen_order << std::endl;
    return 0;
}
CPP

    if ! g++ -std=c++11 -O2 "${src}" -o "${bin}" \
        -lleveldb -lpthread >"${compile_log}" 2>&1; then
        printf 'FAIL: could not compile/link against installed LevelDB library: %s\n' \
            "$(tail -n 3 "${compile_log}" 2>/dev/null | tr '\n' ' ' | cut -c1-300)"
        return 1
    fi

    run_bounded 60 "${run_log}" "${bin}" "${dbpath}" || rc=$?
    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: LevelDB core program exited %s: %s\n' \
            "${rc}" "$(tail -n 5 "${run_log}" 2>/dev/null | tr '\n' ' ' | cut -c1-300)"
        return 1
    fi

    got="$(sed -n 's/^VERIFY_GET=//p' "${run_log}" 2>/dev/null | head -n 1)"
    iter="$(sed -n 's/^VERIFY_ITER=//p' "${run_log}" 2>/dev/null | head -n 1)"
    del="$(sed -n 's/^VERIFY_DELETE=//p' "${run_log}" 2>/dev/null | head -n 1)"
    reopen="$(sed -n 's/^VERIFY_REOPEN=//p' "${run_log}" 2>/dev/null | head -n 1)"

    if [ "${got}" != "3" ]; then
        printf 'FAIL: Get returned <%s>, expected <3>\n' "${got}"
        return 1
    fi
    if [ "${iter}" != "alpha:1,beta:2,delta:4,gamma:3" ]; then
        printf 'FAIL: ordered iteration returned <%s>\n' "${iter}"
        return 1
    fi
    if [ "${del}" != "NOT_FOUND" ]; then
        printf 'FAIL: Delete verification returned <%s>, expected <NOT_FOUND>\n' "${del}"
        return 1
    fi
    if [ "${reopen}" != "alpha,delta,gamma" ]; then
        printf 'FAIL: reopened database iteration returned <%s>\n' "${reopen}"
        return 1
    fi

    printf 'PASS: Put/Get/Delete, ordered iteration and reopen persistence succeeded\n'
}

main() {
    local failures=0

    WORK_DIR="$(mktemp -d)" || {
        printf 'FATAL: could not create temporary workspace\n'
        return 1
    }

    test_version || failures=$((failures + 1))
    test_core_kv || failures=$((failures + 1))

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
