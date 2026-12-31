#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="xmlwf"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc first_line

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    if output="$("${BINARY}" -v 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: %s -v exited %s: %s\n' "${BINARY}" "${rc}" "${output}" >&2
        return 1
    fi

    first_line="${output%%$'\n'*}"
    if [[ "${first_line}" != "xmlwf using expat_${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<xmlwf using expat_%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${first_line}" >&2
        return 1
    fi

    printf 'PASS: exact xmlwf version: %s\n' "${first_line}"
}

test_xmlwf_wellformedness() {
    local output rc
    local valid_xml malformed_xml

    if [[ -z "${WORK_DIR}" ]]; then
        WORK_DIR="$(mktemp -d)"
    fi
    valid_xml="${WORK_DIR}/valid.xml"
    malformed_xml="${WORK_DIR}/malformed.xml"

    printf '%s\n' \
        '<?xml version="1.0" encoding="UTF-8"?>' \
        '<catalog><book id="1">alpha</book><book id="2">beta</book></catalog>' \
        > "${valid_xml}"

    if output="$("${BINARY}" "${valid_xml}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: xmlwf rejected valid XML with exit %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi
    if [[ -n "${output}" ]]; then
        printf 'FAIL: xmlwf produced output for valid XML: %s\n' \
            "${output}" >&2
        return 1
    fi

    printf '%s\n' \
        '<catalog><book id="1">alpha</catalog>' \
        > "${malformed_xml}"

    if output="$("${BINARY}" "${malformed_xml}" 2>&1)"; then
        rc=0
    else
        rc=$?
    fi
    if [[ "${rc}" -ne 2 ]]; then
        printf 'FAIL: xmlwf malformed exit mismatch: expected=<2> actual=<%s> output=<%s>\n' \
            "${rc}" "${output}" >&2
        return 1
    fi
    if [[ -z "${output}" ]]; then
        printf 'FAIL: xmlwf produced no diagnostic for malformed XML\n' >&2
        return 1
    fi

    printf 'PASS: xmlwf validates well-formed and rejects malformed XML\n'
}

test_library_parse() {
    local compile_output rc output
    local probe_src probe_bin
    local version_val="" status_val="" start_val="" end_val="" text_val="" malformed_val=""
    local key value

    if [[ -z "${WORK_DIR}" ]]; then
        WORK_DIR="$(mktemp -d)"
    fi
    probe_src="${WORK_DIR}/probe.c"
    probe_bin="${WORK_DIR}/expat_probe"

    cat > "${probe_src}" <<'EOF'
#include <stdio.h>
#include <string.h>
#include <expat.h>

static int start_count = 0;
static int end_count = 0;
static char text_buf[256];
static size_t text_len = 0;

static void XMLCALL on_start(void *userData, const XML_Char *name,
                             const XML_Char **atts) {
    (void)userData;
    (void)name;
    (void)atts;
    start_count++;
}

static void XMLCALL on_end(void *userData, const XML_Char *name) {
    (void)userData;
    (void)name;
    end_count++;
}

static void XMLCALL on_chars(void *userData, const XML_Char *s, int len) {
    (void)userData;
    if (len > 0 && text_len + (size_t)len < sizeof(text_buf)) {
        memcpy(text_buf + text_len, s, (size_t)len);
        text_len += (size_t)len;
        text_buf[text_len] = '\0';
    }
}

int main(void) {
    const char *xml = "<catalog><book id=\"1\">alpha</book><book id=\"2\">beta</book></catalog>";
    const char *bad = "<catalog><book id=\"1\">alpha</catalog>";
    XML_Parser parser;
    enum XML_Status status;

    parser = XML_ParserCreate(NULL);
    if (parser == NULL) {
        return 1;
    }
    XML_SetElementHandler(parser, on_start, on_end);
    XML_SetCharacterDataHandler(parser, on_chars);
    status = XML_Parse(parser, xml, (int)strlen(xml), 1);
    printf("expat_version=%s\n", XML_ExpatVersion());
    printf("parse_status=%d\n", (int)status);
    printf("start_count=%d\n", start_count);
    printf("end_count=%d\n", end_count);
    printf("text=%s\n", text_buf);
    XML_ParserFree(parser);

    parser = XML_ParserCreate(NULL);
    if (parser == NULL) {
        return 1;
    }
    status = XML_Parse(parser, bad, (int)strlen(bad), 1);
    printf("malformed_status=%d\n", (int)status);
    XML_ParserFree(parser);
    return 0;
}
EOF

    if compile_output="$(gcc -I/usr/local/include -L/usr/local/lib \
        -Wl,-rpath,/usr/local/lib -o "${probe_bin}" "${probe_src}" -lexpat 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: compiling expat probe exited %s: %s\n' \
            "${rc}" "${compile_output}" >&2
        return 1
    fi

    if output="$("${probe_bin}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: expat probe exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    while IFS='=' read -r key value; do
        case "${key}" in
            expat_version) version_val="${value}" ;;
            parse_status) status_val="${value}" ;;
            start_count) start_val="${value}" ;;
            end_count) end_val="${value}" ;;
            text) text_val="${value}" ;;
            malformed_status) malformed_val="${value}" ;;
        esac
    done <<< "${output}"

    if [[ "${version_val}" != "expat_${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: library version mismatch: expected=<expat_%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${version_val}" >&2
        return 1
    fi
    if [[ "${status_val}" != "1" || "${malformed_val}" != "0" ]]; then
        printf 'FAIL: XML_Parse status mismatch: valid=<%s> malformed=<%s>\n' \
            "${status_val}" "${malformed_val}" >&2
        return 1
    fi
    if [[ "${start_val}" != "3" || "${end_val}" != "3" ]]; then
        printf 'FAIL: handler counts mismatch: starts=<%s> ends=<%s>\n' \
            "${start_val}" "${end_val}" >&2
        return 1
    fi
    if [[ "${text_val}" != "alphabeta" ]]; then
        printf 'FAIL: character data mismatch: expected=<alphabeta> actual=<%s>\n' \
            "${text_val}" >&2
        return 1
    fi

    printf 'PASS: libexpat %s parsed XML and rejected malformed input\n' \
        "${version_val}"
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_xmlwf_wellformedness; then
        failures=$((failures + 1))
    fi
    if ! test_library_parse; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
