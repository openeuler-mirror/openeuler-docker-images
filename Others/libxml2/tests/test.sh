#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc first_line expected_numeric major minor micro

    if ! command -v xmllint >/dev/null 2>&1; then
        printf 'FAIL: xmllint binary not found\n' >&2
        return 1
    fi

    if ! command -v pkg-config >/dev/null 2>&1; then
        printf 'FAIL: pkg-config binary not found\n' >&2
        return 1
    fi

    if output="$(pkg-config --modversion libxml2 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: pkg-config --modversion libxml2 exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: pkg-config version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    IFS=. read -r major minor micro <<< "${EXPECTED_VERSION}"
    if [[ ! "${major}" =~ ^[0-9]+$ || ! "${minor}" =~ ^[0-9]+$ || ! "${micro}" =~ ^[0-9]+$ ]]; then
        printf 'FAIL: EXPECTED_VERSION is not dotted numeric: <%s>\n' \
            "${EXPECTED_VERSION}" >&2
        return 1
    fi
    expected_numeric=$(( major * 10000 + minor * 100 + micro ))

    if output="$(xmllint --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: xmllint --version exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    first_line="${output%%$'\n'*}"
    if [[ "${first_line}" != "xmllint: using libxml version ${expected_numeric}" ]]; then
        printf 'FAIL: xmllint version mismatch: expected=<xmllint: using libxml version %s> actual=<%s>\n' \
            "${expected_numeric}" "${first_line}" >&2
        return 1
    fi

    printf 'PASS: exact libxml2 version %s (pkg-config reports %s, xmllint reports %s)\n' \
        "${EXPECTED_VERSION}" "${EXPECTED_VERSION}" "${expected_numeric}"
}

test_xml_parse_xpath() {
    local output rc

    if output="$(printf '%s' '<root><item>hello</item></root>' | \
        xmllint --noout --xpath 'string(/root/item)' - 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: xmllint XPath query exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "hello" ]]; then
        printf 'FAIL: XPath result mismatch: expected=<hello> actual=<%s>\n' \
            "${output}" >&2
        return 1
    fi

    printf 'PASS: xmllint parsed XML and evaluated XPath to hello\n'
}

test_schema_validation() {
    local output rc schema valid invalid

    WORK_DIR="$(mktemp -d)" || {
        printf 'FAIL: mktemp -d failed\n' >&2
        return 1
    }
    schema="${WORK_DIR}/note.xsd"
    valid="${WORK_DIR}/valid.xml"
    invalid="${WORK_DIR}/invalid.xml"

    cat > "${schema}" <<'EOF'
<?xml version="1.0"?>
<xs:schema xmlns:xs="http://www.w3.org/2001/XMLSchema">
  <xs:element name="note">
    <xs:complexType>
      <xs:sequence>
        <xs:element name="to" type="xs:string"/>
      </xs:sequence>
    </xs:complexType>
  </xs:element>
</xs:schema>
EOF

    printf '%s\n' '<note><to>World</to></note>' > "${valid}"
    printf '%s\n' '<note><to>World</to><extra/></note>' > "${invalid}"

    if output="$(xmllint --noout --schema "${schema}" "${valid}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: xmllint schema validation of valid XML exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${valid} validates" ]]; then
        printf 'FAIL: unexpected valid-document message: expected=<%s validates> actual=<%s>\n' \
            "${valid}" "${output}" >&2
        return 1
    fi

    if output="$(xmllint --noout --schema "${schema}" "${invalid}" 2>&1)"; then
        printf 'FAIL: xmllint accepted schema-invalid XML: %s\n' "${output}" >&2
        return 1
    else
        rc=$?
    fi

    if [[ "${rc}" -ne 3 ]]; then
        printf 'FAIL: expected exit code 3 for schema validation failure, got %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != *"${invalid} fails to validate"* ]]; then
        printf 'FAIL: missing schema validation failure message: %s\n' \
            "${output}" >&2
        return 1
    fi

    printf 'PASS: xmllint validated XML against W3C schema and rejected invalid XML\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_xml_parse_xpath; then
        failures=$((failures + 1))
    fi
    if ! test_schema_validation; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
