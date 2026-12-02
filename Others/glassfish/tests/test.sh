#!/bin/bash
#
# KunpengTest functional test for GlassFish (built from the upstream tag).
#
# CI runs this script inside the image with --entrypoint bash, the script
# directory mounted read-only at /tmp/eptest, and EXPECTED_VERSION,
# DOCKER_NAMESPACE, DOCKER_PACKAGE, DOCKER_TAG, DOCKER_IMAGE injected.
#
# The Dockerfile clones eclipse-ee4j/glassfish at ${VERSION} and builds the
# web-profile distribution with "mvn clean install -Pfastest", leaving the
# staged install at appserver/distributions/web/target/stage/glassfish{8|7}.
# The upstream web/pom.xml creates a domain with adminport 4848 and
# instanceport 8080, so this test creates an equivalent temporary domain,
# starts it, deploys a tiny WAR and reads it back over HTTP.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

DOMAIN_NAME="gf-e2e"
APP_NAME="gf-e2e"
ADMIN_PORT=4848
HTTP_PORT=8080

ASADMIN=""
STAGE_ROOT=""
DOMAINDIR=""
APPDIR=""
WAR=""
PWFILE=""
WORKDIR=""

find_asadmin() {
    local candidate
    for candidate in \
        /glassfish/appserver/distributions/web/target/stage/glassfish8/bin/asadmin \
        /glassfish/appserver/distributions/web/target/stage/glassfish7/bin/asadmin; do
        if [ -x "${candidate}" ]; then
            printf '%s\n' "${candidate}"
            return 0
        fi
    done
    candidate="$(find /glassfish -type f -path '*/distributions/web/target/stage/*/bin/asadmin' 2>/dev/null | head -n 1)"
    if [ -n "${candidate}" ] && [ -x "${candidate}" ]; then
        printf '%s\n' "${candidate}"
        return 0
    fi
    candidate="$(command -v asadmin 2>/dev/null || true)"
    if [ -n "${candidate}" ] && [ -x "${candidate}" ]; then
        printf '%s\n' "${candidate}"
        return 0
    fi
    return 1
}

cleanup() {
    local pid i pidfile dpid
    if [ -n "${ASADMIN}" ] && [ -x "${ASADMIN}" ] \
            && [ -n "${DOMAINDIR}" ] && [ -d "${DOMAINDIR}/${DOMAIN_NAME}" ]; then
        "${ASADMIN}" --user admin --passwordfile "${PWFILE}" stop-domain \
            --domaindir "${DOMAINDIR}" --timeout 20 --kill=true "${DOMAIN_NAME}" \
            >/dev/null 2>&1 &
        pid=$!
        i=0
        while kill -0 "${pid}" 2>/dev/null && [ "${i}" -lt 25 ]; do
            sleep 1
            i=$((i + 1))
        done
        if kill -0 "${pid}" 2>/dev/null; then
            kill "${pid}" 2>/dev/null
            wait "${pid}" 2>/dev/null
        fi
        pidfile="${DOMAINDIR}/${DOMAIN_NAME}/config/pid"
        if [ -f "${pidfile}" ]; then
            dpid="$(cat "${pidfile}" 2>/dev/null || true)"
            [ -n "${dpid}" ] && kill "${dpid}" 2>/dev/null
        fi
    fi
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

run_limited() {
    local limit="$1"
    shift
    local pid i rc
    "$@" >"${WORKDIR}/cmd.log" 2>&1 &
    pid=$!
    i=0
    while kill -0 "${pid}" 2>/dev/null && [ "${i}" -lt "${limit}" ]; do
        sleep 1
        i=$((i + 1))
    done
    if kill -0 "${pid}" 2>/dev/null; then
        kill "${pid}" 2>/dev/null
        wait "${pid}" 2>/dev/null
        return 124
    fi
    wait "${pid}"
    rc=$?
    return "${rc}"
}

log_excerpt() {
    printf '%s' "$1" | tr '\n' ' ' | cut -c1-300
}

test_version() {
    local rc out version
    rc=0
    run_limited 60 "${ASADMIN}" version --local || rc=$?
    out="$(cat "${WORKDIR}/cmd.log" 2>/dev/null || true)"
    if [ "${rc}" -eq 124 ]; then
        printf 'FAIL: asadmin version --local timed out\n'
        return 1
    fi
    version="$(printf '%s\n' "${out}" | sed -n 's/.*Version = .* \([^ ]*\) (commit: .*/\1/p' | head -n 1)"
    if [ -n "${version}" ] && [ "${version}" = "${EXPECTED_VERSION}" ]; then
        printf 'PASS: asadmin reports Eclipse GlassFish version %s\n' "${version}"
        return 0
    fi
    printf 'FAIL: expected GlassFish version %s, got %s (output: %s)\n' \
        "${EXPECTED_VERSION}" "${version:-<none>}" "$(log_excerpt "${out}")"
    return 1
}

test_webapp() {
    local rc out template body code i
    template="${STAGE_ROOT}/glassfish/common/templates/gf/appserver-domain.jar"
    if [ ! -f "${template}" ]; then
        printf 'FAIL: GlassFish domain template not found at %s\n' "${template}"
        return 1
    fi

    DOMAINDIR="${WORKDIR}/domains"
    if ! mkdir -p "${DOMAINDIR}"; then
        printf 'FAIL: cannot create temporary domain directory\n'
        return 1
    fi

    rc=0
    run_limited 120 "${ASADMIN}" --user admin create-domain \
        --domaindir "${DOMAINDIR}" \
        --template "${template}" \
        --nopassword \
        --savelogin=false \
        --checkports=false \
        --adminport=${ADMIN_PORT} \
        --instanceport=${HTTP_PORT} \
        "${DOMAIN_NAME}" || rc=$?
    out="$(cat "${WORKDIR}/cmd.log" 2>/dev/null || true)"
    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: create-domain exited %s: %s\n' "${rc}" "$(log_excerpt "${out}")"
        return 1
    fi

    rc=0
    run_limited 150 "${ASADMIN}" --user admin --passwordfile "${PWFILE}" \
        start-domain --domaindir "${DOMAINDIR}" --timeout 90 "${DOMAIN_NAME}" || rc=$?
    out="$(cat "${WORKDIR}/cmd.log" 2>/dev/null || true)"
    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: start-domain exited %s: %s\n' "${rc}" "$(log_excerpt "${out}")"
        return 1
    fi

    APPDIR="${WORKDIR}/webapp"
    if ! mkdir -p "${APPDIR}"; then
        printf 'FAIL: cannot create temporary web application directory\n'
        return 1
    fi
    printf 'glassfish-e2e-ok\n' > "${APPDIR}/index.html"
    WAR="${WORKDIR}/${APP_NAME}.war"
    if ! ( cd "${APPDIR}" && jar cf "${WAR}" index.html ) >"${WORKDIR}/jar.log" 2>&1; then
        printf 'FAIL: could not build test WAR: %s\n' \
            "$(log_excerpt "$(cat "${WORKDIR}/jar.log" 2>/dev/null || true)")"
        return 1
    fi

    rc=0
    run_limited 120 "${ASADMIN}" --user admin --passwordfile "${PWFILE}" \
        --host 127.0.0.1 --port ${ADMIN_PORT} \
        deploy --force=true --name "${APP_NAME}" --contextroot "/${APP_NAME}" "${WAR}" || rc=$?
    out="$(cat "${WORKDIR}/cmd.log" 2>/dev/null || true)"
    if [ "${rc}" -ne 0 ]; then
        printf 'FAIL: deploy exited %s: %s\n' "${rc}" "$(log_excerpt "${out}")"
        return 1
    fi

    rc=0
    run_limited 60 "${ASADMIN}" --user admin --passwordfile "${PWFILE}" \
        --host 127.0.0.1 --port ${ADMIN_PORT} list-applications || rc=$?
    out="$(cat "${WORKDIR}/cmd.log" 2>/dev/null || true)"
    if [ "${rc}" -ne 0 ] || ! printf '%s\n' "${out}" | grep -q "${APP_NAME}"; then
        printf 'FAIL: deployed application %s not listed: %s\n' \
            "${APP_NAME}" "$(log_excerpt "${out}")"
        return 1
    fi

    body=""
    code=""
    i=0
    while [ "${i}" -lt 30 ]; do
        code="$(curl -s -o "${WORKDIR}/body.txt" -w '%{http_code}' \
            --connect-timeout 2 --max-time 5 \
            "http://127.0.0.1:${HTTP_PORT}/${APP_NAME}/index.html" 2>/dev/null || true)"
        if [ "${code}" = "200" ]; then
            body="$(cat "${WORKDIR}/body.txt" 2>/dev/null || true)"
            break
        fi
        sleep 1
        i=$((i + 1))
    done
    if [ "${body}" = "glassfish-e2e-ok" ]; then
        printf 'PASS: GlassFish started, deployed %s and served it over HTTP\n' "${APP_NAME}"
        return 0
    fi
    printf 'FAIL: HTTP GET /%s/index.html returned %s with body: %s\n' \
        "${APP_NAME}" "${code:-<none>}" "$(log_excerpt "${body}")"
    return 1
}

main() {
    local failures=0 asadmin_path
    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/glassfish-test.XXXXXX")" || {
        printf 'FATAL: cannot create temporary directory\n'
        return 1
    }
    PWFILE="${WORKDIR}/admin-password"
    printf 'AS_ADMIN_PASSWORD=\n' > "${PWFILE}"
    chmod 600 "${PWFILE}" 2>/dev/null || true

    asadmin_path="$(find_asadmin || true)"
    if [ -z "${asadmin_path}" ]; then
        printf 'FATAL: GlassFish asadmin not found in the image\n'
        return 1
    fi
    ASADMIN="${asadmin_path}"
    # asadmin lives in <stage>/bin, while the distribution content is
    # under <stage>/glassfish (so templates are <stage>/glassfish/common/...).
    STAGE_ROOT="$(dirname "$(dirname "${ASADMIN}")")"

    test_version || failures=$((failures + 1))
    test_webapp || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"
