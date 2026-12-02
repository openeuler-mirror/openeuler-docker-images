#!/bin/bash
# KunpengTest functional test for Apache Phoenix.
#
# CI executes this file inside the image under test with `--entrypoint bash` and
# the script directory mounted read-only at /tmp/eptest. Injected env vars:
# EXPECTED_VERSION (image version dir name), DOCKER_NAMESPACE, DOCKER_PACKAGE,
# DOCKER_TAG, DOCKER_IMAGE.
#
# The image extracts the Apache Phoenix binary tarball into /usr/local. Phoenix
# ships as a set of shaded jars plus Python CLI wrappers (bin/sqlline.py,
# bin/psql.py); it has no `phoenix --version` command, and the CLI requires a
# running HBase cluster plus a JVM, neither of which is included here, so no
# service is started.
#
# Version is therefore asserted from the release package metadata embedded in the
# shaded jars: META-INF/MANIFEST.MF "Implementation-Version". Maven writes the
# release version there (e.g. "Implementation-Version: 5.3.2"), so it is the
# authoritative build-generated record of the distribution and is compared
# exactly against EXPECTED_VERSION.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

PHOENIX_HOME="/usr/local"

test_version() {
    local out
    out="$(python3 - "${PHOENIX_HOME}" <<'PY'
import glob, sys, zipfile
root = sys.argv[1]
for jar in glob.glob(root + "/phoenix-server-hbase-*.jar"):
    try:
        with zipfile.ZipFile(jar) as zf:
            manifest = zf.read("META-INF/MANIFEST.MF").decode("utf-8", "replace")
    except Exception:
        continue
    for line in manifest.splitlines():
        if line.startswith("Implementation-Version:"):
            print(line.split(":", 1)[1].strip())
            sys.exit(0)
sys.exit(1)
PY
)"
    if [ "${out}" = "${EXPECTED_VERSION}" ]; then
        echo "PASS: phoenix Implementation-Version ${out}"
        return 0
    fi
    echo "FAIL: expected phoenix Implementation-Version ${EXPECTED_VERSION}, got '${out:-<none>}'"
    return 1
}

test_jdbc_driver() {
    local found
    found="$(python3 - "${PHOENIX_HOME}" <<'PY'
import glob, sys, zipfile
root = sys.argv[1]
for jar in glob.glob(root + "/phoenix-client-embedded-hbase-*.jar"):
    try:
        with zipfile.ZipFile(jar) as zf:
            if "org/apache/phoenix/jdbc/PhoenixDriver.class" in zf.namelist():
                print("present")
                sys.exit(0)
    except Exception:
        continue
sys.exit(1)
PY
)"
    if [ "${found}" = "present" ]; then
        echo "PASS: JDBC driver class org.apache.phoenix.jdbc.PhoenixDriver present"
        return 0
    fi
    echo "FAIL: org.apache.phoenix.jdbc.PhoenixDriver not found in phoenix client jar"
    return 1
}

main() {
    local failures=0
    test_version || failures=$((failures + 1))
    test_jdbc_driver || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi
    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"