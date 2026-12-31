#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

test_version() {
    local output rc

    if ! command -v python3 >/dev/null 2>&1; then
        printf 'FAIL: python3 not found in runtime image\n' >&2
        return 1
    fi

    if output="$(python3 -c 'import minio; print(minio.__version__)' 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: minio version query exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact minio.__version__: %s\n' "${output}"
}

test_core_s3_protocol() {
    local output rc

    if output="$(python3 - <<'PY' 2>&1
import io
import re
import sys
import threading
from datetime import datetime, timedelta
from http.server import BaseHTTPRequestHandler, HTTPServer
from urllib.parse import parse_qs, urlsplit

from minio import Minio


def check(condition, message):
    if not condition:
        print(message, file=sys.stderr)
        sys.exit(1)


seen_requests = []
stored_objects = {}
list_buckets_xml = (
    '<?xml version="1.0" encoding="UTF-8"?>'
    '<ListAllMyBucketsResult xmlns="http://s3.amazonaws.com/doc/2006-03-01/">'
    '<Owner><ID>minio</ID><DisplayName>minio</DisplayName></Owner>'
    '<Buckets>'
    '<Bucket><Name>alpha-bucket</Name>'
    '<CreationDate>2024-01-02T03:04:05.000Z</CreationDate></Bucket>'
    '<Bucket><Name>beta-bucket</Name>'
    '<CreationDate>2024-01-02T03:04:06.000Z</CreationDate></Bucket>'
    '</Buckets>'
    '</ListAllMyBucketsResult>'
).encode()


class StubHandler(BaseHTTPRequestHandler):
    def log_message(self, fmt, *args):
        return

    def _record(self, method):
        auth = self.headers.get("Authorization", "")
        seen_requests.append((method, self.path, auth))
        check(
            auth.startswith("AWS4-HMAC-SHA256 "),
            "request is not AWS SigV4 signed: %s %s auth=<%s>"
            % (method, self.path, auth),
        )
        check(
            "Credential=minioadmin/" in auth and "Signature=" in auth,
            "unexpected SigV4 credential/signature: %s" % auth,
        )

    def _send_body(self, status, body, content_type="application/xml"):
        self.send_response(status)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        self._record("GET")
        if self.path == "/":
            self._send_body(200, list_buckets_xml)
            return
        if self.path in stored_objects:
            self._send_body(
                200, stored_objects[self.path],
                content_type="application/octet-stream",
            )
            return
        self._send_body(404, b"")

    def do_HEAD(self):
        self._record("HEAD")
        if self.path == "/alpha-bucket":
            self.send_response(200)
            self.send_header("Content-Length", "0")
            self.end_headers()
            return
        self.send_response(404)
        self.send_header("Content-Length", "0")
        self.end_headers()

    def do_PUT(self):
        self._record("PUT")
        length = int(self.headers.get("Content-Length", "0"))
        body = self.rfile.read(length)
        stored_objects[self.path] = body
        self.send_response(200)
        self.send_header("ETag", '"0123456789abcdef0123456789abcdef"')
        self.send_header("Content-Length", "0")
        self.end_headers()


server = HTTPServer(("127.0.0.1", 0), StubHandler)
port = server.server_address[1]
thread = threading.Thread(target=server.serve_forever, daemon=True)
thread.start()
try:
    client = Minio(
        "127.0.0.1:%d" % port,
        access_key="minioadmin",
        secret_key="miniosecret",
        secure=False,
        region="us-east-1",
    )

    buckets = client.list_buckets()
    names = [bucket.name for bucket in buckets]
    check(
        names == ["alpha-bucket", "beta-bucket"],
        "list_buckets returned unexpected buckets: %r" % (names,),
    )

    check(
        client.bucket_exists("alpha-bucket") is True,
        "bucket_exists(alpha-bucket) should be True",
    )
    check(
        client.bucket_exists("missing-bucket") is False,
        "bucket_exists(missing-bucket) should be False",
    )

    payload = b"minio-py-roundtrip-payload-7.2.20"
    result = client.put_object(
        "roundtrip-bucket",
        "hello.txt",
        io.BytesIO(payload),
        len(payload),
        content_type="text/plain",
    )
    check(
        result.etag == "0123456789abcdef0123456789abcdef",
        "put_object returned unexpected etag: %r" % (result.etag,),
    )
    response = client.get_object("roundtrip-bucket", "hello.txt")
    try:
        downloaded = response.read()
    finally:
        response.close()
        response.release_conn()
    check(
        downloaded == payload,
        "object roundtrip mismatch: expected=<%r> actual=<%r>"
        % (payload, downloaded),
    )

    signer = Minio(
        "127.0.0.1:9000",
        access_key="minioadmin",
        secret_key="miniosecret",
        secure=False,
        region="us-east-1",
    )
    request_date = datetime(2024, 1, 2, 3, 4, 5)
    url = signer.presigned_get_object(
        "my-bucket",
        "my-object",
        expires=timedelta(hours=1),
        request_date=request_date,
    )
    url_again = signer.presigned_get_object(
        "my-bucket",
        "my-object",
        expires=timedelta(hours=1),
        request_date=request_date,
    )
    check(url == url_again, "presigned URL is not deterministic: %s" % url)
    parts = urlsplit(url)
    check(
        parts.scheme == "http"
        and parts.netloc == "127.0.0.1:9000"
        and parts.path == "/my-bucket/my-object",
        "unexpected presigned URL target: %s" % url,
    )
    query = parse_qs(parts.query)
    expected_query = {
        "X-Amz-Algorithm": "AWS4-HMAC-SHA256",
        "X-Amz-Credential": "minioadmin/20240102/us-east-1/s3/aws4_request",
        "X-Amz-Date": "20240102T030405Z",
        "X-Amz-Expires": "3600",
        "X-Amz-SignedHeaders": "host",
    }
    for key, expected in expected_query.items():
        actual = query.get(key, [None])[0]
        check(
            actual == expected,
            "presigned query %s mismatch: expected=<%s> actual=<%s>"
            % (key, expected, actual),
        )
    signature = query.get("X-Amz-Signature", [None])[0]
    check(
        signature is not None and re.fullmatch(r"[0-9a-f]{64}", signature),
        "unexpected presigned signature: %r" % (signature,),
    )

    check(
        len(seen_requests) >= 5,
        "expected at least 5 signed S3 requests, saw %d" % len(seen_requests),
    )
finally:
    server.shutdown()
    server.server_close()
    thread.join(timeout=5)

print(
    "list_buckets=%s bucket_exists=true/false "
    "object_roundtrip=%d bytes presigned_sig_len=%d"
    % (",".join(names), len(payload), len(signature))
)
PY
)"; then
        printf 'PASS: signed S3 protocol roundtrip and presigned URL: %s\n' \
            "${output}"
    else
        rc=$?
        printf 'FAIL: minio core protocol test exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_core_s3_protocol; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
