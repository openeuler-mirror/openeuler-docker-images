#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORK_DIR=""
LIB_DIRS="-L/usr/local/lib64 -L/usr/local/lib"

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
    local src="${WORK_DIR}/version_probe.cpp"
    local bin="${WORK_DIR}/version_probe"
    local output rc

    cat > "${src}" <<'EOF'
#include <cstdio>
#include "tinyxml2.h"

int main() {
    std::printf("%d.%d.%d\n",
                TIXML2_MAJOR_VERSION,
                TIXML2_MINOR_VERSION,
                TIXML2_PATCH_VERSION);
    return 0;
}
EOF

    if ! g++ -std=c++11 -I/usr/local/include "${src}" ${LIB_DIRS} -ltinyxml2 -o "${bin}" 2>"${WORK_DIR}/version_compile.err"; then
        fail "failed to compile version probe against installed tinyxml2: $(cat "${WORK_DIR}/version_compile.err")"
        return 1
    fi

    if output="$("${bin}" 2>&1)"; then
        :
    else
        rc=$?
        fail "version probe exited ${rc}: ${output}"
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        fail "version mismatch: expected=<${EXPECTED_VERSION}> actual=<${output}>"
        return 1
    fi

    printf 'PASS: exact tinyxml2 version from installed header: %s\n' "${output}"
}

test_core_function() {
    local src="${WORK_DIR}/xml_probe.cpp"
    local bin="${WORK_DIR}/xml_probe"
    local output rc

    cat > "${src}" <<'EOF'
#include <cstdio>
#include <cstring>
#include "tinyxml2.h"

int main() {
    tinyxml2::XMLDocument doc;
    if (doc.Parse("<config><server host=\"localhost\" port=\"8080\">"
                  "<name>alpha</name></server></config>") != tinyxml2::XML_SUCCESS) {
        std::fprintf(stderr, "parse of valid document failed\n");
        return 10;
    }

    tinyxml2::XMLElement* root = doc.FirstChildElement("config");
    if (root == nullptr) {
        std::fprintf(stderr, "missing config element\n");
        return 11;
    }
    tinyxml2::XMLElement* server = root->FirstChildElement("server");
    if (server == nullptr) {
        std::fprintf(stderr, "missing server element\n");
        return 12;
    }
    const char* host = server->Attribute("host");
    if (host == nullptr || std::strcmp(host, "localhost") != 0) {
        std::fprintf(stderr, "unexpected host attribute: %s\n",
                     host == nullptr ? "(null)" : host);
        return 13;
    }
    tinyxml2::XMLElement* name = server->FirstChildElement("name");
    if (name == nullptr) {
        std::fprintf(stderr, "missing name element\n");
        return 14;
    }
    const char* text = name->GetText();
    if (text == nullptr || std::strcmp(text, "alpha") != 0) {
        std::fprintf(stderr, "unexpected name text: %s\n",
                     text == nullptr ? "(null)" : text);
        return 15;
    }

    name->SetText("beta");

    tinyxml2::XMLPrinter printer;
    doc.Print(&printer);
    const char* serialized = printer.CStr();
    if (serialized == nullptr || std::strstr(serialized, "beta") == nullptr) {
        std::fprintf(stderr, "serialized XML missing updated value\n");
        return 17;
    }

    tinyxml2::XMLDocument roundtrip;
    if (roundtrip.Parse(serialized) != tinyxml2::XML_SUCCESS) {
        std::fprintf(stderr, "parse of serialized XML failed\n");
        return 18;
    }
    tinyxml2::XMLElement* rt_root = roundtrip.FirstChildElement("config");
    tinyxml2::XMLElement* rt_server = rt_root ? rt_root->FirstChildElement("server") : nullptr;
    tinyxml2::XMLElement* rt_name = rt_server ? rt_server->FirstChildElement("name") : nullptr;
    const char* rt_text = rt_name ? rt_name->GetText() : nullptr;
    if (rt_text == nullptr || std::strcmp(rt_text, "beta") != 0) {
        std::fprintf(stderr, "roundtrip text mismatch: %s\n",
                     rt_text == nullptr ? "(null)" : rt_text);
        return 19;
    }

    tinyxml2::XMLDocument invalid;
    if (invalid.Parse("<root><unclosed></root>") == tinyxml2::XML_SUCCESS) {
        std::fprintf(stderr, "malformed XML was accepted\n");
        return 20;
    }

    std::printf("TINYXML2_OK:%s:%s\n", host, rt_text);
    return 0;
}
EOF

    if ! g++ -std=c++11 -I/usr/local/include "${src}" ${LIB_DIRS} -ltinyxml2 -o "${bin}" 2>"${WORK_DIR}/xml_compile.err"; then
        fail "failed to compile XML probe against installed tinyxml2: $(cat "${WORK_DIR}/xml_compile.err")"
        return 1
    fi

    if output="$("${bin}" 2>&1)"; then
        :
    else
        rc=$?
        fail "XML probe exited ${rc}: ${output}"
        return 1
    fi

    if [[ "${output}" != "TINYXML2_OK:localhost:beta" ]]; then
        fail "unexpected XML probe output: ${output}"
        return 1
    fi

    printf 'PASS: parse, attribute read, text update, serialize and roundtrip\n'
}

main() {
    local failures=0

    WORK_DIR="$(mktemp -d)"
    if [[ ! -d "${WORK_DIR}" ]]; then
        printf 'FAIL: cannot create temporary working directory\n' >&2
        return 1
    fi

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_core_function; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
