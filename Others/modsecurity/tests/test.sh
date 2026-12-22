#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

PREFIX="/usr/local/modsecurity"
PKGCONFIG_DIR="${PREFIX}/lib/pkgconfig"
RULES_CHECK="${PREFIX}/bin/modsec-rules-check"
LICENSE_FILE="/usr/local/share/licenses/modsecurity/LICENSE"
CONFIG_FILE="/etc/modsecurity/modsecurity.conf-recommended"
UNICODE_FILE="/etc/modsecurity/unicode.mapping"
WORKDIR=""

cleanup() {
    if [[ -n "${WORKDIR}" && -d "${WORKDIR}" ]]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

fail() {
    printf 'FAIL: %s\n' "$*" >&2
}

require_command() {
    local tool="$1"
    if ! command -v "${tool}" >/dev/null 2>&1; then
        fail "required runtime command not found: ${tool}"
        return 1
    fi
}

pkg_config() {
    PKG_CONFIG_PATH="${PKGCONFIG_DIR}" pkg-config "$@"
}

test_version() {
    local actual

    if ! actual="$(pkg_config --modversion modsecurity 2>&1)"; then
        fail "pkg-config --modversion modsecurity failed: ${actual}"
        return 1
    fi

    if [[ "${actual}" != "${EXPECTED_VERSION}" ]]; then
        fail "version mismatch: expected=<${EXPECTED_VERSION}> actual=<${actual}>"
        return 1
    fi

    printf 'PASS: pkg-config reports modsecurity %s\n' "${actual}"
}

test_installed_files() {
    local file

    for file in \
        "${PREFIX}/include/modsecurity/modsecurity.h" \
        "${PREFIX}/include/modsecurity/transaction.h" \
        "${PREFIX}/lib/pkgconfig/modsecurity.pc" \
        "${LICENSE_FILE}" \
        "${CONFIG_FILE}" \
        "${UNICODE_FILE}"; do
        if [[ ! -f "${file}" ]]; then
            fail "expected file missing: ${file}"
            return 1
        fi
    done

    if ! compgen -G "${PREFIX}/lib/libmodsecurity.so*" >/dev/null; then
        fail "libmodsecurity shared library missing under ${PREFIX}/lib"
        return 1
    fi

    if [[ ! -x "${RULES_CHECK}" ]]; then
        fail "modsec-rules-check not found or not executable: ${RULES_CHECK}"
        return 1
    fi

    printf 'PASS: headers, libraries, tools, license and configuration installed\n'
}

test_rules_check() {
    local rules_file="${WORKDIR}/rules.conf"
    local output rc

    cat > "${rules_file}" <<'EOF'
SecRuleEngine On
SecRequestBodyAccess On
SecRule ARGS "@contains attack" "id:1001,phase:2,deny,status:403,msg:'Attack detected'"
EOF

    if output="$("${RULES_CHECK}" "${rules_file}" 2>&1)"; then
        :
    else
        rc=$?
        fail "modsec-rules-check exited ${rc}: ${output}"
        return 1
    fi

    if [[ "${output}" != *"Loaded 1 rules."* || "${output}" != *"Test ok."* ]]; then
        fail "modsec-rules-check did not report rule load success: ${output}"
        return 1
    fi

    local bad_rules_file="${WORKDIR}/bad_rules.conf"
    cat > "${bad_rules_file}" <<'EOF'
SecRule ARGS "@contains attack" "id:notanumber,phase:2,deny,status:403"
EOF

    if output="$("${RULES_CHECK}" "${bad_rules_file}" 2>&1)"; then
        fail "modsec-rules-check accepted a malformed rule file: ${output}"
        return 1
    else
        rc=$?
    fi

    if [[ "${output}" != *"Test failed."* ]]; then
        fail "modsec-rules-check did not report malformed rule failure: ${output}"
        return 1
    fi

    printf 'PASS: modsec-rules-check validated a valid file and rejected a malformed file\n'
}

test_c_api() {
    local src="${WORKDIR}/modsec_probe.c"
    local bin="${WORKDIR}/modsec_probe"
    local cflags libs output rc

    if ! cflags="$(pkg_config --cflags modsecurity 2>&1)"; then
        fail "pkg-config --cflags modsecurity failed: ${cflags}"
        return 1
    fi
    if ! libs="$(pkg_config --libs modsecurity 2>&1)"; then
        fail "pkg-config --libs modsecurity failed: ${libs}"
        return 1
    fi

    cat > "${src}" <<'EOF'
#include <stdio.h>
#include <string.h>
#include "modsecurity/modsecurity.h"
#include "modsecurity/rules_set.h"
#include "modsecurity/transaction.h"

static int run_request(ModSecurity *modsec, RulesSet *rules,
                       const char *uri, int expect_block,
                       int *status_out)
{
    Transaction *transaction;
    ModSecurityIntervention intervention;
    int rc;

    transaction = msc_new_transaction(modsec, rules, NULL);
    if (transaction == NULL) {
        fprintf(stderr, "transaction creation failed for %s\n", uri);
        return 1;
    }

    memset(&intervention, 0, sizeof(intervention));

    if (msc_process_connection(transaction, "127.0.0.1", 12345,
                               "127.0.0.1", 80) == 0) {
        fprintf(stderr, "msc_process_connection failed\n");
        msc_transaction_cleanup(transaction);
        return 1;
    }
    if (msc_process_uri(transaction, uri, "GET", "1.1") == 0) {
        fprintf(stderr, "msc_process_uri failed\n");
        msc_transaction_cleanup(transaction);
        return 1;
    }
    if (msc_add_request_header(transaction,
            (const unsigned char *)"Host",
            (const unsigned char *)"example.com") == 0) {
        fprintf(stderr, "msc_add_request_header failed\n");
        msc_transaction_cleanup(transaction);
        return 1;
    }
    if (msc_process_request_headers(transaction) == 0) {
        fprintf(stderr, "msc_process_request_headers failed\n");
        msc_transaction_cleanup(transaction);
        return 1;
    }
    if (msc_process_request_body(transaction) == 0) {
        fprintf(stderr, "msc_process_request_body failed\n");
        msc_transaction_cleanup(transaction);
        return 1;
    }

    rc = msc_intervention(transaction, &intervention);
    if (expect_block) {
        if (rc == 0) {
            fprintf(stderr, "expected intervention for %s but none occurred\n", uri);
            msc_transaction_cleanup(transaction);
            return 1;
        }
        if (intervention.status != 403) {
            fprintf(stderr, "expected status 403 for %s, got %d\n",
                    uri, intervention.status);
            msc_intervention_cleanup(&intervention);
            msc_transaction_cleanup(transaction);
            return 1;
        }
    } else if (rc != 0) {
        fprintf(stderr, "unexpected intervention for %s (status %d)\n",
                uri, intervention.status);
        msc_intervention_cleanup(&intervention);
        msc_transaction_cleanup(transaction);
        return 1;
    }

    if (status_out != NULL) {
        *status_out = intervention.status;
    }
    msc_intervention_cleanup(&intervention);
    msc_transaction_cleanup(transaction);
    return 0;
}

int main(void)
{
    static const char *rules_text =
        "SecRuleEngine On\n"
        "SecRequestBodyAccess On\n"
        "SecRule ARGS \"@contains attack\" "
        "\"id:1001,phase:2,deny,status:403,msg:'Attack detected'\"\n";
    ModSecurity *modsec;
    RulesSet *rules;
    const char *error = NULL;
    int loaded;
    int status = 0;

    modsec = msc_init();
    if (modsec == NULL) {
        fprintf(stderr, "msc_init failed\n");
        return 1;
    }
    rules = msc_create_rules_set();
    if (rules == NULL) {
        fprintf(stderr, "msc_create_rules_set failed\n");
        msc_cleanup(modsec);
        return 1;
    }

    loaded = msc_rules_add(rules, rules_text, &error);
    if (loaded < 0) {
        fprintf(stderr, "msc_rules_add failed: %s\n",
                error != NULL ? error : "(no error message)");
        if (error != NULL) {
            msc_rules_error_cleanup(error);
        }
        msc_rules_cleanup(rules);
        msc_cleanup(modsec);
        return 1;
    }

    if (run_request(modsec, rules, "/?q=attack", 1, &status) != 0) {
        msc_rules_cleanup(rules);
        msc_cleanup(modsec);
        return 1;
    }
    printf("BLOCKED_STATUS=%d\n", status);

    if (run_request(modsec, rules, "/?q=safe", 0, NULL) != 0) {
        msc_rules_cleanup(rules);
        msc_cleanup(modsec);
        return 1;
    }
    printf("BENIGN_ALLOWED\n");

    msc_rules_cleanup(rules);
    msc_cleanup(modsec);
    printf("MODSECURITY_OK\n");
    return 0;
}
EOF

    if output="$(gcc ${cflags} "${src}" -o "${bin}" ${libs} 2>&1)"; then
        :
    else
        rc=$?
        fail "compiling/linking against libmodsecurity failed (exit ${rc}): ${output}"
        return 1
    fi

    if output="$("${bin}" 2>&1)"; then
        :
    else
        rc=$?
        fail "libmodsecurity probe exited ${rc}: ${output}"
        return 1
    fi

    if [[ "${output}" != *"BLOCKED_STATUS=403"* ]]; then
        fail "deny rule did not produce status 403 intervention: ${output}"
        return 1
    fi
    if [[ "${output}" != *"BENIGN_ALLOWED"* ]]; then
        fail "benign request was not allowed through: ${output}"
        return 1
    fi
    if [[ "${output}" != *"MODSECURITY_OK"* ]]; then
        fail "libmodsecurity probe output incomplete: ${output}"
        return 1
    fi

    printf 'PASS: C API loaded a rule, blocked an attack and allowed a benign request\n'
}

main() {
    local failures=0

    for tool in gcc pkg-config mktemp; do
        if ! require_command "${tool}"; then
            failures=$((failures + 1))
        fi
    done
    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    WORKDIR="$(mktemp -d /tmp/modsecurity_test.XXXXXX)" || {
        fail "could not create temporary working directory"
        return 1
    }

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_installed_files; then
        failures=$((failures + 1))
    fi
    if ! test_rules_check; then
        failures=$((failures + 1))
    fi
    if ! test_c_api; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
