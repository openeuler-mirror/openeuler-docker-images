#!/bin/bash
# KunpengTest functional test for Apache Atlas.
#
# CI executes this script inside the image under test with `--entrypoint bash`
# and this directory mounted read-only at /tmp/eptest. The injected working
# directory is /tmp/eptest, so all Atlas paths below are absolute. Injected
# env vars: EXPECTED_VERSION, DOCKER_NAMESPACE, DOCKER_PACKAGE, DOCKER_TAG,
# DOCKER_IMAGE.
#
# The Dockerfile installs the Apache Atlas server distribution at
# /atlas-server (EXPOSE 21000) and ships conf/atlas-env.sh with
# MANAGE_LOCAL_HBASE=true and MANAGE_LOCAL_SOLR=true, so bin/atlas_start.py
# brings up embedded HBase + Solr before the Atlas web service. Because the
# service is not started by the harness (--entrypoint bash overrides the image
# command), this test starts it explicitly, waits for the admin endpoint with a
# bounded poll, then checks the authenticated runtime version and a metadata
# write/read/search round trip.
#
# Atlas startup is driven by upstream distro/src/bin/atlas_start.py, whose
# wait_for_startup(confdir, 300) allows up to 300s for the web UI. Starting
# HBase, Solr and Atlas together therefore takes minutes on first boot; the
# poll below is bounded by a fixed iteration count rather than an unbounded
# wait.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

ATLAS_HOME="/atlas-server"
ATLAS_URL="http://localhost:21000"
ATLAS_USER="admin"
ATLAS_PASS="admin"
# 84 polls * 5s = 420s upper bound, above the 300s upstream startup timeout.
POLL_INTERVAL=5
POLL_COUNT=84

WORKDIR=""
SERVER_PID=""
ENTITY_GUID=""
ATLAS_READY=0

cleanup() {
    # atlas_stop.py stops Atlas plus the local Solr/ZooKeeper/HBase it started.
    python3 "${ATLAS_HOME}/bin/atlas_stop.py" >/dev/null 2>&1 || true
    if [ -n "${SERVER_PID}" ]; then
        kill "${SERVER_PID}" 2>/dev/null || true
    fi
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

start_atlas() {
    ( cd "${ATLAS_HOME}" && exec python3 bin/atlas_start.py ) \
        >"${WORKDIR}/atlas_start.log" 2>&1 &
    SERVER_PID=$!
}

wait_for_atlas() {
    local i=0 code
    while [ "${i}" -lt "${POLL_COUNT}" ]; do
        code="$(curl -s -o "${WORKDIR}/version.json" -w '%{http_code}' \
            --connect-timeout 3 --max-time 5 \
            -u "${ATLAS_USER}:${ATLAS_PASS}" \
            "${ATLAS_URL}/api/atlas/admin/version" 2>/dev/null)"
        if [ "${code}" = "200" ]; then
            ATLAS_READY=1
            return 0
        fi
        sleep "${POLL_INTERVAL}"
        i=$((i + 1))
    done
    return 1
}

test_version() {
    local version
    version="$(python3 -c \
        'import json,sys; print(json.load(open(sys.argv[1])).get("Version",""))' \
        "${WORKDIR}/version.json" 2>/dev/null)"
    if [ "${version}" = "${EXPECTED_VERSION}" ]; then
        echo "PASS: Atlas admin API reports exact version ${version}"
        return 0
    fi
    echo "FAIL: expected Atlas version '${EXPECTED_VERSION}', got '${version}'"
    return 1
}

write_typedef() {
    cat >"${WORKDIR}/typedef.json" <<'JSON'
{
  "enumDefs": [],
  "structDefs": [],
  "classificationDefs": [],
  "entityDefs": [
    {
      "name": "kp_test_entity",
      "description": "KunpengTest entity type",
      "superTypes": ["Referenceable"],
      "attributeDefs": [
        {
          "name": "kp_name",
          "typeName": "string",
          "isOptional": false,
          "cardinality": "SINGLE",
          "valuesMinCount": 1,
          "valuesMaxCount": 1,
          "isUnique": false,
          "isIndexable": true
        }
      ]
    }
  ],
  "relationshipDefs": []
}
JSON
}

test_metadata_roundtrip() {
    local code guid detail

    write_typedef

    code="$(curl -s -o "${WORKDIR}/typedef_resp.json" -w '%{http_code}' \
        --connect-timeout 5 --max-time 60 \
        -u "${ATLAS_USER}:${ATLAS_PASS}" \
        -H 'Content-Type: application/json' -X POST \
        --data-binary @"${WORKDIR}/typedef.json" \
        "${ATLAS_URL}/api/atlas/v2/types/typedefs" 2>/dev/null)"
    if [ "${code}" != "200" ] || ! grep -q '"name":"kp_test_entity"' "${WORKDIR}/typedef_resp.json"; then
        echo "FAIL: could not create Atlas entity type via /api/atlas/v2/types/typedefs (http=${code})"
        return 1
    fi

    cat >"${WORKDIR}/entity.json" <<'JSON'
{
  "entity": {
    "typeName": "kp_test_entity",
    "attributes": {
      "qualifiedName": "kp.test.entity.1",
      "kp_name": "hello-kunpeng"
    }
  }
}
JSON

    code="$(curl -s -o "${WORKDIR}/entity_resp.json" -w '%{http_code}' \
        --connect-timeout 5 --max-time 60 \
        -u "${ATLAS_USER}:${ATLAS_PASS}" \
        -H 'Content-Type: application/json' -X POST \
        --data-binary @"${WORKDIR}/entity.json" \
        "${ATLAS_URL}/api/atlas/v2/entity" 2>/dev/null)"
    if [ "${code}" != "200" ]; then
        echo "FAIL: could not create Atlas entity (http=${code})"
        return 1
    fi

    guid="$(python3 -c \
        'import json,sys; d=json.load(open(sys.argv[1])); print(next(iter(d.get("guidAssignments",{}).values()),""))' \
        "${WORKDIR}/entity_resp.json" 2>/dev/null)"
    if [ -z "${guid}" ]; then
        echo "FAIL: Atlas entity creation returned no GUID"
        return 1
    fi
    ENTITY_GUID="${guid}"

    code="$(curl -s -o "${WORKDIR}/entity_get.json" -w '%{http_code}' \
        --connect-timeout 5 --max-time 30 \
        -u "${ATLAS_USER}:${ATLAS_PASS}" \
        "${ATLAS_URL}/api/atlas/v2/entity/guid/${guid}" 2>/dev/null)"
    detail="$(python3 -c \
        'import json,sys
d=json.load(open(sys.argv[1]))
e=d.get("entity",{})
a=e.get("attributes",{})
print("%s|%s|%s" % (e.get("typeName",""), a.get("qualifiedName",""), a.get("kp_name","")))' \
        "${WORKDIR}/entity_get.json" 2>/dev/null)"

    if [ "${code}" = "200" ] && [ "${detail}" = "kp_test_entity|kp.test.entity.1|hello-kunpeng" ]; then
        echo "PASS: created entity ${guid} and read back its attributes"
        return 0
    fi
    echo "FAIL: entity read back mismatch (http=${code}, got='${detail}')"
    return 1
}

test_search_index() {
    local i=0 code found
    while [ "${i}" -lt 30 ]; do
        code="$(curl -s -o "${WORKDIR}/search.json" -w '%{http_code}' \
            --connect-timeout 5 --max-time 30 \
            -u "${ATLAS_USER}:${ATLAS_PASS}" \
            "${ATLAS_URL}/api/atlas/v2/search/basic?typeName=kp_test_entity&query=kp.test.entity.1" 2>/dev/null)"
        if [ "${code}" = "200" ]; then
            found="$(python3 -c \
                'import json,sys
d=json.load(open(sys.argv[1]))
for e in d.get("entities",[]):
    if e.get("guid") == sys.argv[2]:
        print("yes")
        break' \
                "${WORKDIR}/search.json" "${ENTITY_GUID}" 2>/dev/null)"
            if [ "${found}" = "yes" ]; then
                echo "PASS: Solr-backed search returns the created entity ${ENTITY_GUID}"
                return 0
            fi
        fi
        sleep 2
        i=$((i + 1))
    done
    echo "FAIL: created entity ${ENTITY_GUID} was not returned by Atlas search (http=${code})"
    return 1
}

main() {
    local failures=0

    WORKDIR="$(mktemp -d)"
    if [ -z "${WORKDIR}" ] || [ ! -d "${WORKDIR}" ]; then
        echo "FATAL: could not create temporary work directory"
        return 1
    fi

    start_atlas
    if ! wait_for_atlas; then
        echo "FATAL: Atlas did not become ready within $((POLL_INTERVAL * POLL_COUNT))s"
        return 1
    fi

    test_version          || failures=$((failures + 1))
    test_metadata_roundtrip || failures=$((failures + 1))
    test_search_index     || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi
    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"
