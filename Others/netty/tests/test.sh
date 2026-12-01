#!/bin/bash
# KunpengTest functional test for netty (echo server + library version).
#
# CI executes this file inside the image under test with --entrypoint bash and
# the script directory mounted read-only at /tmp/eptest. Injected env vars:
# EXPECTED_VERSION (image version dir name, e.g. "4.2.21"), DOCKER_NAMESPACE,
# DOCKER_PACKAGE, DOCKER_TAG, DOCKER_IMAGE.
#
# The image builds the demo `demo.NettyDemo` (a Netty echo server) against the
# published `io.netty:netty-all:${VERSION}.Final` Maven artifact. Its CMD runs
#   java -cp target/netty-demo-1.0-SNAPSHOT.jar demo.NettyDemo
# which listens on port 8080 and echoes back any bytes it receives. The service
# does not auto-start under `--entrypoint bash`, so this test (1) reads the
# exact netty library version bundled in the shaded jar and (2) starts the
# server in the background, polls for readiness and asserts a real TCP echo
# round-trip.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

JAR="/opt/netty/target/netty-demo-1.0-SNAPSHOT.jar"
SERVER_PID=""
WORKDIR=""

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

# The shaded demo jar embeds the whole netty-all library. Netty's canonical
# runtime version API is io.netty.util.Version.identify(), which reports the
# exact artifact version (e.g. "4.2.21.Final") of the bundled netty modules.
test_version() {
    local src out expected
    if [ ! -f "${JAR}" ]; then
        echo "FATAL: netty demo jar not found: ${JAR}"
        return 1
    fi

    src="${WORKDIR}/NettyVersionProbe.java"
    cat > "${src}" <<'JAVA'
import io.netty.util.Version;
import java.util.Map;

public class NettyVersionProbe {
    public static void main(String[] args) throws Exception {
        String v = null;
        Map<String, Version> ids = Version.identify();
        if (ids != null) {
            for (Version x : ids.values()) {
                String av = x.artifactVersion();
                if (av != null && !av.isEmpty()) {
                    v = av;
                    break;
                }
            }
        }
        if (v == null) {
            java.io.InputStream in = NettyVersionProbe.class.getClassLoader()
                    .getResourceAsStream("io/netty/util/version.properties");
            if (in != null) {
                java.util.Properties p = new java.util.Properties();
                p.load(in);
                v = p.getProperty(".version");
                if (v == null) {
                    v = p.getProperty("version");
                }
            }
        }
        if (v == null) {
            v = "NO_NETTY_VERSION";
        }
        System.out.println(v);
    }
}
JAVA

    out="$(java -cp "${JAR}" "${src}" 2>&1 || true)"
    expected="${EXPECTED_VERSION}.Final"
    if [ "${out}" = "${expected}" ]; then
        echo "PASS: exact netty library version ${out}"
        return 0
    fi
    echo "FAIL: expected netty ${expected}, got '${out}'"
    return 1
}

test_echo_server() {
    local i ready reply
    if [ ! -f "${JAR}" ]; then
        echo "FATAL: netty demo jar not found: ${JAR}"
        return 1
    fi

    java -cp "${JAR}" demo.NettyDemo > "${WORKDIR}/server.log" 2>&1 &
    SERVER_PID=$!

    # The demo prints "Echo server started on port 8080" right after the server
    # socket is bound, which is the documented readiness signal (see README).
    ready=0
    i=0
    while [ "${i}" -lt 30 ]; do
        i=$((i + 1))
        if grep -q "Echo server started on port 8080" "${WORKDIR}/server.log" 2>/dev/null; then
            ready=1
            break
        fi
        if ! kill -0 "${SERVER_PID}" 2>/dev/null; then
            break
        fi
        sleep 1
    done

    if [ "${ready}" -ne 1 ]; then
        if ! kill -0 "${SERVER_PID}" 2>/dev/null; then
            echo "FAIL: echo server exited before becoming ready on port 8080"
        else
            echo "FAIL: echo server did not become ready on port 8080 within 30s"
        fi
        return 1
    fi

    exec 2>/dev/null 3<>/dev/tcp/127.0.0.1/8080 || {
        echo "FAIL: cannot connect to echo server on port 8080"
        return 1
    }
    printf 'hello' >&3
    reply=""
    IFS= read -r -n 5 -t 5 reply <&3 || true
    exec 3>&- 3<&-

    if [ "${reply}" = "hello" ]; then
        echo "PASS: echo server round-trip returned '${reply}'"
        return 0
    fi
    echo "FAIL: echo server replied '${reply}', expected 'hello'"
    return 1
}

main() {
    local failures=0
    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/netty-test.XXXXXX")"

    test_version      || failures=$((failures + 1))
    test_echo_server  || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi
    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"