#!/bin/bash
# KunpengTest: version-evidence=upstream
# The upstream release tag (ts-vX.Y.Z) versions the monorepo's TypeScript SDK,
# while the Python mem0ai distribution keeps an independent version. This test
# therefore validates the installed artifact's upstream tag provenance from pip
# metadata instead of comparing mem0ai's distribution version with EXPECTED_VERSION.
#
# CI invokes this script inside the image under test with --entrypoint bash.
# The image installs mem0ai from the upstream tag tarball, installs pymilvus,
# fastapi and uvicorn, and serves /app/app.py on port 8888.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORKDIR=""
cleanup() {
    [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ] && rm -rf "${WORKDIR}"
}
trap cleanup EXIT

test_version() {
    local out rc version
    if out="$(python3 - 2>&1 <<'PY'
import importlib.metadata as md
import json
import os
import re
import sys

expected = os.environ["EXPECTED_VERSION"]
dist = md.distribution("mem0ai")
raw = dist.read_text("direct_url.json")
if not raw:
    print("ERROR: mem0ai direct_url.json is missing")
    sys.exit(1)
info = json.loads(raw)
url = info.get("url", "")
expected_suffix = "/archive/refs/tags/ts-v{}.tar.gz".format(expected)
if not url.endswith(expected_suffix):
    print("ERROR: installed source URL {!r} does not match tag ts-v{}".format(url, expected))
    sys.exit(1)
digest = (info.get("archive_info") or {}).get("hash", "")
if not re.fullmatch(r"sha256=[0-9a-f]{64}", digest):
    print("ERROR: missing immutable archive digest: {!r}".format(digest))
    sys.exit(1)
version = dist.version or ""
if not re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+[0-9A-Za-z.+!-]*", version):
    print("ERROR: invalid mem0ai distribution version: {!r}".format(version))
    sys.exit(1)
print("SOURCE_TAG_OK {} {}".format(version, url))
PY
)"; then
        rc=0
    else
        rc=$?
    fi
    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: version provenance check failed (rc=%s): %s\n' "${rc}" \
            "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-300)"
        return 1
    fi
    if ! printf '%s\n' "${out}" | grep -q '^SOURCE_TAG_OK '; then
        printf 'FAIL: unexpected version provenance output: %s\n' \
            "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-300)"
        return 1
    fi
    version="$(printf '%s\n' "${out}" | sed -n 's/^SOURCE_TAG_OK \([^ ]*\) .*/\1/p' | head -n 1)"
    printf 'PASS: mem0ai installed from upstream tag ts-v%s (distribution version %s)\n' \
        "${EXPECTED_VERSION}" "${version}"
}

test_memory_roundtrip() {
    local out rc sub
    sub="${WORKDIR}/roundtrip"
    mkdir -p "${sub}"
    if out="$(python3 - "${sub}" 2>&1 <<'PY'
import json
import logging
import os
import sys
import threading
import warnings
from http.server import BaseHTTPRequestHandler, HTTPServer

logging.disable(logging.CRITICAL)
warnings.filterwarnings("ignore")

work = sys.argv[1]
os.environ["MEM0_TELEMETRY"] = "False"
os.environ["MEM0_DIR"] = os.path.join(work, "mem0dir")


class EmbeddingHandler(BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def do_POST(self):
        length = int(self.headers.get("Content-Length", "0"))
        body = json.loads(self.rfile.read(length) or b"{}")
        inputs = body.get("input", [])
        if isinstance(inputs, str):
            inputs = [inputs]
        dims = body.get("dimensions") or 4
        data = []
        for idx, text in enumerate(inputs):
            lowered = text.lower()
            vector = [
                1.0 if ("blue" in lowered or "falcon" in lowered) else 0.0,
                1.0 if "codename" in lowered else 0.0,
                0.5,
                0.25,
            ]
            data.append({
                "object": "embedding",
                "index": idx,
                "embedding": (vector + [0.0] * dims)[:dims],
            })
        payload = json.dumps({
            "object": "list",
            "data": data,
            "model": body.get("model", "stub-embed"),
            "usage": {"prompt_tokens": 1, "total_tokens": 1},
        }).encode()
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(payload)))
        self.end_headers()
        self.wfile.write(payload)


def run():
    server = HTTPServer(("127.0.0.1", 0), EmbeddingHandler)
    port = server.server_address[1]
    thread = threading.Thread(target=server.serve_forever, daemon=True)
    thread.start()
    try:
        base_url = "http://127.0.0.1:{}/v1".format(port)
        config = {
            "vector_store": {
                "provider": "qdrant",
                "config": {
                    "path": os.path.join(work, "qdrant"),
                    "collection_name": "ci_memories",
                    "embedding_model_dims": 4,
                },
            },
            "llm": {
                "provider": "openai",
                "config": {
                    "openai_base_url": base_url,
                    "model": "stub-chat",
                    "api_key": "EMPTY",
                },
            },
            "embedder": {
                "provider": "openai",
                "config": {
                    "openai_base_url": base_url,
                    "model": "stub-embed",
                    "api_key": "EMPTY",
                    "embedding_dims": 4,
                },
            },
            "history_db_path": os.path.join(work, "history.db"),
        }

        from mem0 import Memory

        memory = Memory.from_config(config)
        text = "The project codename is Blue-Falcon"
        added = memory.add(
            [{"role": "user", "content": text}],
            user_id="ci-user",
            infer=False,
        )
        results = added.get("results") or []
        if len(results) != 1:
            print("ERROR: expected one added memory, got {}".format(results))
            return 1
        record = results[0]
        memory_id = record.get("id")
        if record.get("memory") != text or record.get("event") != "ADD" or not memory_id:
            print("ERROR: unexpected add result: {}".format(record))
            return 1

        found = memory.search(
            "Blue-Falcon",
            filters={"user_id": "ci-user"},
            top_k=5,
        )
        matches = [
            item for item in (found.get("results") or [])
            if item.get("id") == memory_id and item.get("memory") == text
        ]
        if not matches:
            print("ERROR: added memory not found in search results: {}".format(found))
            return 1

        print("MEMORY_ROUNDTRIP_OK {}".format(memory_id))
        return 0
    finally:
        server.shutdown()
        server.server_close()


try:
    exit_code = run()
except Exception as exc:
    print("ERROR: {}: {}".format(type(exc).__name__, exc))
    exit_code = 1
sys.exit(exit_code)
PY
)"; then
        rc=0
    else
        rc=$?
    fi
    if [ "${rc}" -ne 0 ] || ! printf '%s\n' "${out}" | grep -q '^MEMORY_ROUNDTRIP_OK '; then
        printf 'FAIL: mem0 add/search roundtrip failed (rc=%s): %s\n' "${rc}" \
            "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-300)"
        return 1
    fi
    printf 'PASS: mem0 add/search roundtrip stored and retrieved the exact memory\n'
}

test_app_service() {
    local out rc sub
    sub="${WORKDIR}/app"
    mkdir -p "${sub}"
    if out="$(python3 - "${sub}" 2>&1 <<'PY'
import json
import logging
import os
import re
import sys
import threading
import time
import warnings
import urllib.error
import urllib.request
from http.server import BaseHTTPRequestHandler, HTTPServer

logging.disable(logging.CRITICAL)
warnings.filterwarnings("ignore")

work = sys.argv[1]
os.environ["MEM0_TELEMETRY"] = "False"
os.environ["MEM0_DIR"] = os.path.join(work, "mem0dir")
os.environ["MEM0_TOKEN"] = "ci-token"
os.environ["MEM0_VECTOR_URL"] = "http://127.0.0.1:19530"
os.environ["MEM0_COLLECTION"] = "memories"
os.environ["MEM0_EMBED_DIMS"] = "1024"
os.environ["MEM0_METRIC"] = "COSINE"


class StubOpenAIHandler(BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def do_POST(self):
        length = int(self.headers.get("Content-Length", "0"))
        body = json.loads(self.rfile.read(length) or b"{}")
        if self.path.rstrip("/").endswith("/embeddings"):
            inputs = body.get("input", [])
            if isinstance(inputs, str):
                inputs = [inputs]
            dims = int(body.get("dimensions") or os.environ.get("MEM0_EMBED_DIMS", "1024"))
            data = []
            for idx, text in enumerate(inputs):
                lowered = str(text).lower()
                vec = [0.0] * dims
                if "blue" in lowered or "falcon" in lowered or "codename" in lowered:
                    vec[0] = 1.0
                else:
                    vec[1] = 1.0
                vec[2] = 0.25
                data.append({"object": "embedding", "index": idx, "embedding": vec})
            payload = json.dumps({
                "object": "list",
                "data": data,
                "model": body.get("model", "stub-embed"),
                "usage": {"prompt_tokens": 1, "total_tokens": 1},
            }).encode()
        else:
            payload = json.dumps({
                "id": "chatcmpl-stub",
                "object": "chat.completion",
                "created": 0,
                "model": body.get("model", "stub-chat"),
                "choices": [{
                    "index": 0,
                    "message": {"role": "assistant", "content": "{}"},
                    "finish_reason": "stop",
                }],
                "usage": {"prompt_tokens": 1, "completion_tokens": 1, "total_tokens": 2},
            }).encode()
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(payload)))
        self.end_headers()
        self.wfile.write(payload)


class FakeIndexParams:
    def __init__(self):
        self.items = []

    def add_index(self, **kwargs):
        self.items.append(kwargs)


class FakeMilvusClient:
    _stores = {}
    clients = []

    def __init__(self, uri="", token="", db_name="", **kwargs):
        self.uri = uri
        self.token = token
        self.db_name = db_name
        self.collections = FakeMilvusClient._stores.setdefault((uri, db_name), {})
        FakeMilvusClient.clients.append(self)

    def get_server_type(self):
        return "milvus"

    def has_collection(self, collection_name, **kwargs):
        return collection_name in self.collections

    def describe_collection(self, collection_name, **kwargs):
        col = self.collections.get(collection_name) or {}
        schema = col.get("schema")
        fields = []
        if schema is not None:
            for field in schema.fields:
                fields.append({"name": field.name})
        return {"fields": fields}

    def prepare_index_params(self):
        return FakeIndexParams()

    def create_collection(self, collection_name, schema=None, index_params=None, **kwargs):
        self.collections[collection_name] = {
            "schema": schema,
            "indexes": list(getattr(index_params, "items", []) or []),
            "rows": {},
        }

    def _rows(self, collection_name):
        col = self.collections.get(collection_name)
        if col is None:
            col = {"schema": None, "indexes": [], "rows": {}}
            self.collections[collection_name] = col
        return col["rows"]

    @staticmethod
    def _matches(metadata, filter_expr):
        if not filter_expr:
            return True
        for key, value in re.findall(r'metadata\["([^"]+)"\] == "([^"]*)"', filter_expr):
            if str((metadata or {}).get(key)) != value:
                return False
        return True

    @staticmethod
    def _cosine(a, b):
        if not a or not b or len(a) != len(b):
            return 0.0
        dot = sum(x * y for x, y in zip(a, b))
        na = sum(x * x for x in a) ** 0.5
        nb = sum(y * y for y in b) ** 0.5
        if na == 0.0 or nb == 0.0:
            return 0.0
        return dot / (na * nb)

    def insert(self, collection_name, data, **kwargs):
        if isinstance(data, dict):
            data = [data]
        rows = self._rows(collection_name)
        ids = []
        text = ""
        for record in data:
            rid = str(record["id"])
            rows[rid] = {
                "id": rid,
                "vectors": list(record.get("vectors") or []),
                "metadata": dict(record.get("metadata") or {}),
                "text": record.get("text", ""),
            }
            ids.append(rid)
            text = record.get("text", "")
        return {"insert_count": len(ids), "ids": ids, "text": text}

    def upsert(self, collection_name, data, **kwargs):
        if isinstance(data, dict):
            data = [data]
        return self.insert(collection_name, data, **kwargs)

    def get(self, collection_name, ids, **kwargs):
        if isinstance(ids, str):
            ids = [ids]
        rows = self._rows(collection_name)
        result = []
        for rid in ids:
            row = rows.get(str(rid))
            if row is not None:
                result.append({
                    "id": row["id"],
                    "vectors": row["vectors"],
                    "metadata": row["metadata"],
                })
        return result

    def delete(self, collection_name, ids, **kwargs):
        if isinstance(ids, str):
            ids = [ids]
        rows = self._rows(collection_name)
        removed = 0
        for rid in ids:
            if str(rid) in rows:
                del rows[str(rid)]
                removed += 1
        return {"delete_count": removed}

    def search(self, collection_name, data, limit=10, filter=None,
               anns_field=None, output_fields=None, **kwargs):
        if anns_field == "sparse":
            return [[]]
        query = data[0] if isinstance(data, list) and data else data
        if isinstance(query, str):
            return [[]]
        rows = self._rows(collection_name)
        hits = []
        for row in rows.values():
            if not self._matches(row.get("metadata"), filter):
                continue
            score = self._cosine(query, row.get("vectors"))
            hits.append({
                "id": row["id"],
                "distance": score,
                "entity": {"metadata": row["metadata"], "text": row.get("text", "")},
            })
        hits.sort(key=lambda item: item["distance"], reverse=True)
        return [hits[:limit]]

    def query(self, collection_name, filter=None, limit=100, **kwargs):
        rows = self._rows(collection_name)
        result = []
        for row in rows.values():
            if not self._matches(row.get("metadata"), filter):
                continue
            result.append({
                "id": row["id"],
                "vectors": row["vectors"],
                "metadata": row["metadata"],
            })
            if len(result) >= limit:
                break
        return result

    def list_collections(self):
        return list(self.collections.keys())

    def drop_collection(self, collection_name):
        self.collections.pop(collection_name, None)

    def get_collection_stats(self, collection_name):
        return {"row_count": len(self._rows(collection_name))}


def http_call(method, path, payload=None, headers=None):
    body = None if payload is None else json.dumps(payload).encode()
    hdrs = dict(headers or {})
    if body is not None:
        hdrs.setdefault("Content-Type", "application/json")
        hdrs["Content-Length"] = str(len(body))
    req = urllib.request.Request(
        "http://127.0.0.1:8888" + path,
        data=body,
        method=method,
        headers=hdrs,
    )
    try:
        with urllib.request.urlopen(req, timeout=10) as resp:
            return resp.status, resp.read()
    except urllib.error.HTTPError as exc:
        return exc.code, exc.read()


embed_server = HTTPServer(("127.0.0.1", 0), StubOpenAIHandler)
embed_port = embed_server.server_address[1]
embed_thread = threading.Thread(target=embed_server.serve_forever, daemon=True)
embed_thread.start()

uvicorn_server = None
try:
    base_url = "http://127.0.0.1:{}/v1".format(embed_port)
    os.environ["MEM0_LLM_BASE"] = base_url
    os.environ["MEM0_EMB_BASE"] = base_url

    import pymilvus
    from pymilvus import CollectionSchema
    import mem0.vector_stores.milvus as mem0_milvus
    mem0_milvus.MilvusClient = FakeMilvusClient

    sys.path.insert(0, "/app")
    from uvicorn.importer import import_from_string
    app_instance = import_from_string("app:app")

    if not FakeMilvusClient.clients:
        raise RuntimeError("mem0 MilvusDB did not construct a MilvusClient")
    client = FakeMilvusClient.clients[0]
    if client.uri != "http://127.0.0.1:19530":
        raise RuntimeError("unexpected Milvus uri: {!r}".format(client.uri))
    main_col = client.collections.get("memories")
    if not main_col:
        raise RuntimeError("mem0 MilvusDB did not create collection 'memories'")
    schema = main_col.get("schema")
    if not isinstance(schema, CollectionSchema):
        raise RuntimeError("mem0 MilvusDB did not build a pymilvus CollectionSchema")
    field_map = {field.name: field for field in schema.fields}
    expected_fields = {"id", "vectors", "metadata", "text", "sparse"}
    if not expected_fields <= set(field_map):
        raise RuntimeError("Milvus schema missing fields: {!r}".format(sorted(field_map)))
    if field_map["vectors"].params.get("dim") != 1024:
        raise RuntimeError("Milvus vector field dimension mismatch: {!r}".format(
            field_map["vectors"].params))
    if len(schema.functions) != 1 or schema.functions[0].name != "bm25":
        raise RuntimeError("Milvus schema missing BM25 function")

    import uvicorn
    config = uvicorn.Config(
        app_instance,
        host="127.0.0.1",
        port=8888,
        log_level="critical",
        access_log=False,
    )
    uvicorn_server = uvicorn.Server(config)
    server_thread = threading.Thread(target=uvicorn_server.run, daemon=True)
    server_thread.start()
    deadline = time.time() + 30
    while not uvicorn_server.started:
        if time.time() > deadline:
            raise RuntimeError("uvicorn service did not become ready within 30s")
        time.sleep(0.05)

    status, content = http_call("GET", "/healthz")
    if status != 200:
        raise RuntimeError("/healthz status {}: {!r}".format(status, content))
    health = json.loads(content)
    if health != {"ok": True, "dims": 1024}:
        raise RuntimeError("unexpected /healthz payload: {!r}".format(health))

    body = {
        "messages": [{"role": "user", "content": "hello"}],
        "scope": "ci-scope",
        "metadata": {"k": "v"},
        "infer": False,
    }
    status, content = http_call("POST", "/memories", payload=body)
    if status != 401:
        raise RuntimeError("missing bearer token should be 401, got {}: {!r}".format(status, content))
    status, content = http_call(
        "POST", "/memories",
        headers={"Authorization": "Bearer wrong-token"},
        payload=body,
    )
    if status != 401:
        raise RuntimeError("wrong bearer token should be 401, got {}: {!r}".format(status, content))

    bad = {
        "messages": [{"role": "user", "content": "password: hunter2"}],
        "scope": "ci-scope",
        "infer": False,
    }
    status, content = http_call(
        "POST", "/memories",
        headers={"Authorization": "Bearer ci-token"},
        payload=bad,
    )
    if status != 422:
        raise RuntimeError("credential-like content should be 422, got {}: {!r}".format(status, content))

    text = "The project codename is Blue-Falcon"
    valid = {
        "messages": [{"role": "user", "content": text}],
        "scope": "ci-scope",
        "metadata": {"k": "v"},
        "infer": False,
    }
    status, content = http_call(
        "POST", "/memories",
        headers={"Authorization": "Bearer ci-token"},
        payload=valid,
    )
    if status != 200:
        raise RuntimeError("add failed {}: {!r}".format(status, content))
    added = json.loads(content)
    added_results = added.get("results") or []
    if len(added_results) != 1:
        raise RuntimeError("unexpected add response: {!r}".format(added))
    record = added_results[0]
    memory_id = record.get("id")
    if not memory_id or record.get("memory") != text or record.get("event") != "ADD":
        raise RuntimeError("unexpected add record: {!r}".format(record))
    stored_rows = client.collections["memories"]["rows"]
    if memory_id not in stored_rows:
        raise RuntimeError("real mem0 MilvusDB insert did not persist memory {!r}".format(memory_id))
    stored_meta = stored_rows[memory_id]["metadata"]
    if stored_meta.get("user_id") != "ci-scope" or stored_meta.get("k") != "v":
        raise RuntimeError("stored metadata did not map scope/metadata: {!r}".format(stored_meta))

    search_body = {"query": "Blue-Falcon", "scope": "ci-scope", "top_k": 3}
    status, content = http_call(
        "POST", "/search",
        headers={"Authorization": "Bearer ci-token"},
        payload=search_body,
    )
    if status != 200:
        raise RuntimeError("search failed {}: {!r}".format(status, content))
    found = json.loads(content)
    matches = [
        item for item in (found.get("results") or [])
        if item.get("id") == memory_id and item.get("memory") == text
    ]
    if not matches:
        raise RuntimeError("real mem0 MilvusDB search did not return added memory: {!r}".format(found))

    status, content = http_call(
        "DELETE",
        "/memories/{}".format(memory_id),
        headers={"Authorization": "Bearer ci-token"},
    )
    if status != 200:
        raise RuntimeError("delete failed {}: {!r}".format(status, content))
    if memory_id in client.collections["memories"]["rows"]:
        raise RuntimeError("real mem0 delete did not remove memory {!r}".format(memory_id))

    status, content = http_call(
        "POST", "/search",
        headers={"Authorization": "Bearer ci-token"},
        payload=search_body,
    )
    if status != 200:
        raise RuntimeError("post-delete search failed {}: {!r}".format(status, content))
    if json.loads(content).get("results"):
        raise RuntimeError("deleted memory still searchable: {!r}".format(content))

    print("APP_SERVICE_OK")
except Exception as exc:
    print("ERROR: {}: {}".format(type(exc).__name__, exc))
    sys.exit(1)
finally:
    if uvicorn_server is not None:
        uvicorn_server.should_exit = True
    embed_server.shutdown()
    embed_server.server_close()
PY
)"; then
        rc=0
    else
        rc=$?
    fi
    if [ "${rc}" -ne 0 ] || ! printf '%s\n' "${out}" | grep -q '^APP_SERVICE_OK$'; then
        printf 'FAIL: app service test failed (rc=%s): %s\n' "${rc}" \
            "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-400)"
        return 1
    fi
    printf 'PASS: uvicorn mem0 service verified Milvus schema, auth (missing/wrong token), credential rejection, real Memory add/search/delete via HTTP\n'
}

main() {
    local failures=0
    WORKDIR="$(mktemp -d)" || {
        printf 'FATAL: unable to create temporary work directory\n'
        return 1
    }
    test_version || failures=$((failures + 1))
    test_memory_roundtrip || failures=$((failures + 1))
    test_app_service || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"
