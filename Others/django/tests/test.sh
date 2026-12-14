#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

DJANGO_ADMIN="django-admin"
PYTHON="python3"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

fail() {
    printf 'FAIL: %s\n' "$*" >&2
}

test_version() {
    local output rc

    if ! command -v "${DJANGO_ADMIN}" >/dev/null 2>&1; then
        fail "binary not found: ${DJANGO_ADMIN}"
        return 1
    fi

    if output="$("${DJANGO_ADMIN}" --version 2>&1)"; then
        :
    else
        rc=$?
        fail "django-admin --version exited ${rc}: ${output}"
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        fail "version mismatch: expected=<${EXPECTED_VERSION}> actual=<${output}>"
        return 1
    fi

    printf 'PASS: exact version %s\n' "${output}"
}

test_project_and_data_path() {
    local output rc
    local pycode

    WORK_DIR="$(mktemp -d /tmp/django-test.XXXXXX)" || {
        fail "cannot create temporary working directory"
        return 1
    }

    if output="$(cd "${WORK_DIR}" && "${DJANGO_ADMIN}" startproject mysite 2>&1)"; then
        :
    else
        rc=$?
        fail "django-admin startproject exited ${rc}: ${output}"
        return 1
    fi

    if [[ ! -f "${WORK_DIR}/mysite/manage.py" || ! -f "${WORK_DIR}/mysite/mysite/settings.py" ]]; then
        fail "startproject did not create manage.py and mysite/settings.py"
        return 1
    fi
    printf 'PASS: project creation\n'

    cd "${WORK_DIR}/mysite" || {
        fail "cannot enter generated project directory"
        return 1
    }

    if output="$("${PYTHON}" manage.py check 2>&1)"; then
        :
    else
        rc=$?
        fail "manage.py check exited ${rc}: ${output}"
        return 1
    fi

    if [[ "${output}" != *"System check identified no issues"* ]]; then
        fail "manage.py check did not report a clean system check: ${output}"
        return 1
    fi
    printf 'PASS: system check\n'

    if output="$("${PYTHON}" manage.py migrate --noinput 2>&1)"; then
        :
    else
        rc=$?
        fail "manage.py migrate --noinput exited ${rc}: ${output}"
        return 1
    fi

    if [[ ! -s "${WORK_DIR}/mysite/db.sqlite3" ]]; then
        fail "migrate did not create a non-empty db.sqlite3"
        return 1
    fi
    printf 'PASS: migrations created the database\n'

    pycode='
from django.conf import settings
from django.contrib.auth import get_user_model
from django.test import Client

settings.ALLOWED_HOSTS = ["testserver"]
User = get_user_model()
User.objects.filter(username="oe_smoke").delete()
User.objects.create_user(username="oe_smoke", password="oe-smoke-pass-123")
assert User.objects.get(username="oe_smoke").check_password("oe-smoke-pass-123")
response = Client().get("/admin/login/")
assert response.status_code == 200, response.status_code
assert "csrfmiddlewaretoken" in response.content.decode("utf-8")
print("SMOKE_OK")
'

    if output="$("${PYTHON}" manage.py shell -v 0 -c "${pycode}" 2>&1)"; then
        :
    else
        rc=$?
        fail "ORM write/read and HTTP request smoke test exited ${rc}: ${output}"
        return 1
    fi

    if [[ "${output}" != "SMOKE_OK" ]]; then
        fail "unexpected smoke test output: <${output}>"
        return 1
    fi
    printf 'PASS: ORM write/read and admin HTTP request\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_project_and_data_path; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
