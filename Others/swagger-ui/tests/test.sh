#!/bin/bash

# KunpengTest functional test for swagger-ui.
#
# The image installs the `swagger-ui` npm package globally
# (`npm install -g swagger-ui@VERSION`). swagger-ui is a static HTML/JS/CSS
# front-end with no CLI entry point, so:
#   - the installed version is read from the npm package metadata
#     (<npm global root>/swagger-ui/package.json "version") and compared
#     exactly against EXPECTED_VERSION;
#   - the core function is verified by serving the dist/ assets over HTTP with
#     node's built-in http server and asserting the bundle is served with the
#     exported SwaggerUIBundle symbol.
#
# CI runs this file inside the image under test with `--entrypoint bash`, the
# script directory mounted read-only at /tmp/eptest, and injects EXPECTED_VERSION.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

APP_NAME="swagger-ui"
WORKDIR=""
SERVER_PID=""

cleanup() {
    if [ -n "${SERVER_PID}" ]; then
        kill "${SERVER_PID}" 2>/dev/null
        wait "${SERVER_PID}" 2>/dev/null
    fi
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

npm_global_root() {
    local root
    root="$(npm root -g 2>/dev/null | grep -v '^$' | tail -n 1)"
    if [ -n "${root}" ] && [ -d "${root}" ]; then
        printf '%s\n' "${root}"
        return 0
    fi
    printf '%s\n' "/usr/local/lib/node_modules"
}

test_version() {
    local node_bin root pkg_file out reported
    node_bin="$(command -v node 2>/dev/null || true)"
    if [ -z "${node_bin}" ]; then
        printf 'FAIL: node binary not found in PATH\n'
        return 1
    fi
    root="$(npm_global_root)"
    pkg_file="${root}/swagger-ui/package.json"
    if [ ! -f "${pkg_file}" ]; then
        printf 'FAIL: swagger-ui package.json not found at %s\n' "${pkg_file}"
        return 1
    fi
    out="$("${node_bin}" -e 'console.log(JSON.parse(require("fs").readFileSync(process.argv[1], "utf8")).version)' "${pkg_file}" 2>&1 || true)"
    reported="$(printf '%s\n' "${out}" | tr -d '[:space:]')"
    if [ "${reported}" = "${EXPECTED_VERSION}" ]; then
        printf 'PASS: swagger-ui package version %s (exact)\n' "${reported}"
        return 0
    fi
    printf 'FAIL: expected swagger-ui version %s, got <%s>\n' "${EXPECTED_VERSION}" "${reported}"
    return 1
}

test_serve_dist() {
    local node_bin root dist_dir out port i
    node_bin="$(command -v node 2>/dev/null || true)"
    if [ -z "${node_bin}" ]; then
        printf 'FAIL: node binary not found in PATH\n'
        return 1
    fi
    root="$(npm_global_root)"
    dist_dir="${root}/swagger-ui/dist"
    if [ ! -f "${dist_dir}/swagger-ui-bundle.js" ]; then
        printf 'FAIL: swagger-ui dist bundle missing at %s/swagger-ui-bundle.js\n' "${dist_dir}"
        return 1
    fi

    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/swagger-ui-test.XXXXXX")"
    cat > "${WORKDIR}/server.js" <<'JS'
const http = require('http');
const fs = require('fs');
const path = require('path');
const root = process.argv[2];
const mime = { '.js': 'application/javascript', '.css': 'text/css', '.html': 'text/html' };
const srv = http.createServer(function (req, res) {
    const file = path.join(root, path.basename(req.url.split('?')[0]));
    fs.readFile(file, function (err, data) {
        if (err) { res.writeHead(404); res.end('not found'); return; }
        res.writeHead(200, { 'Content-Type': mime[path.extname(file)] || 'application/octet-stream' });
        res.end(data);
    });
});
srv.listen(0, '127.0.0.1', function () {
    console.log('LISTENING ' + srv.address().port);
});
JS

    cat > "${WORKDIR}/client.js" <<'JS'
const http = require('http');
const url = process.argv[2];
const symbol = process.argv[3];
const req = http.get(url, function (res) {
    let body = '';
    res.setEncoding('utf8');
    res.on('data', function (c) { body += c; });
    res.on('end', function () {
        console.log('STATUS ' + res.statusCode);
        console.log('LENGTH ' + body.length);
        console.log(body.indexOf(symbol) >= 0 ? 'SYMBOL_FOUND' : 'SYMBOL_MISSING');
    });
});
req.setTimeout(10000, function () {
    console.log('ERROR request timeout');
    req.destroy();
});
req.on('error', function (e) {
    console.log('ERROR ' + e.message);
});
JS

    "${node_bin}" "${WORKDIR}/server.js" "${dist_dir}" > "${WORKDIR}/server.log" 2>&1 &
    SERVER_PID=$!

    port=""
    i=0
    while [ "${i}" -lt 30 ]; do
        port="$(sed -n 's/^LISTENING //p' "${WORKDIR}/server.log" 2>/dev/null | tail -n 1)"
        if [ -n "${port}" ]; then
            break
        fi
        if ! kill -0 "${SERVER_PID}" 2>/dev/null; then
            printf 'FAIL: swagger-ui static server exited with: %s\n' \
                "$(tr '\n' ' ' < "${WORKDIR}/server.log" | cut -c1-200)"
            return 1
        fi
        sleep 1
        i=$((i + 1))
    done
    if [ -z "${port}" ]; then
        printf 'FAIL: swagger-ui static server did not become ready after %s polls\n' "${i}"
        return 1
    fi

    out="$("${node_bin}" "${WORKDIR}/client.js" "http://127.0.0.1:${port}/swagger-ui-bundle.js" "SwaggerUIBundle" 2>&1 || true)"
    if printf '%s\n' "${out}" | grep -q '^STATUS 200$' \
        && printf '%s\n' "${out}" | grep -q 'SYMBOL_FOUND' \
        && printf '%s\n' "${out}" | grep -qE '^LENGTH [1-9][0-9]{5,}$'; then
        printf 'PASS: served dist/swagger-ui-bundle.js over HTTP with SwaggerUIBundle export\n'
        return 0
    fi
    printf 'FAIL: unexpected swagger-ui static serve response: %s\n' \
        "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-300)"
    return 1
}

main() {
    local failures=0
    test_version || failures=$((failures + 1))
    test_serve_dist || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"
