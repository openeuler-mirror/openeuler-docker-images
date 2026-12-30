#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"
BINARY="hyphy"
WORK_DIR=""
TIMEOUT_PID=""

cleanup() {
    if [[ -n "${TIMEOUT_PID}" ]]; then
        kill "${TIMEOUT_PID}" 2>/dev/null
        wait "${TIMEOUT_PID}" 2>/dev/null
    fi
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

run_bounded() {
    local limit="$1"
    local outfile="$2"
    shift 2
    local rc waited=0

    : > "${outfile}"
    "$@" >"${outfile}" 2>&1 &
    TIMEOUT_PID=$!
    while kill -0 "${TIMEOUT_PID}" 2>/dev/null; do
        if (( waited >= limit )); then
            kill "${TIMEOUT_PID}" 2>/dev/null
            wait "${TIMEOUT_PID}" 2>/dev/null
            TIMEOUT_PID=""
            return 124
        fi
        sleep 1
        waited=$((waited + 1))
    done
    wait "${TIMEOUT_PID}"
    rc=$?
    TIMEOUT_PID=""
    return "${rc}"
}

test_version() {
    local out_file output rc version_line tag version rest

    if [[ -z "${WORK_DIR}" ]]; then
        WORK_DIR="$(mktemp -d)"
    fi

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    out_file="${WORK_DIR}/version.out"
    if run_bounded 60 "${out_file}" "${BINARY}" --version; then
        :
    else
        rc=$?
        output="$(<"${out_file}")"
        if (( rc == 124 )); then
            printf 'FAIL: version command timed out after 60s: %s\n' "${output}" >&2
        else
            printf 'FAIL: version command exited %s: %s\n' "${rc}" "${output}" >&2
        fi
        return 1
    fi

    output="$(<"${out_file}")"
    version_line="${output%%$'\n'*}"
    read -r tag version rest <<< "${version_line}"
    version="${version%(MP)}"

    if [[ "${tag}" != "HYPHY" || "${version}" != "${EXPECTED_VERSION}" || "${rest}" != for\ * ]]; then
        printf 'FAIL: version mismatch: expected=<HYPHY %s ...> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${version_line}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${version_line}"
}

write_fel_validator() {
    cat > "${WORK_DIR}/validate_fel.awk" <<'AWK'
BEGIN {
    exp_hdr[0] = "alpha"
    exp_hdr[1] = "beta"
    exp_hdr[2] = "alpha=beta"
    exp_hdr[3] = "LRT"
    exp_hdr[4] = "p-value"
    exp_hdr[5] = "Total branch length"
}

function fail(msg) {
    if (!failed) {
        failed = 1
        errmsg = msg
    }
}

function skipws(   c) {
    while (pos <= len) {
        c = substr(s, pos, 1)
        if (c == " " || c == "\t" || c == "\n" || c == "\r") {
            pos++
        } else {
            break
        }
    }
}

function parse_string(   c, e, out) {
    skipws()
    if (substr(s, pos, 1) != "\"") {
        fail("expected string at byte " pos)
        return 0
    }
    pos++
    out = ""
    while (pos <= len) {
        c = substr(s, pos, 1)
        if (c == "\"") {
            pos++
            rv_type = "string"
            rv_str = out
            return 1
        }
        if (c == "\\") {
            pos++
            if (pos > len) {
                fail("unterminated string escape")
                return 0
            }
            e = substr(s, pos, 1)
            if (e == "\"" || e == "\\" || e == "/") {
                out = out e
                pos++
            } else if (e == "b") {
                out = out "\b"
                pos++
            } else if (e == "f") {
                out = out "\f"
                pos++
            } else if (e == "n") {
                out = out "\n"
                pos++
            } else if (e == "r") {
                out = out "\r"
                pos++
            } else if (e == "t") {
                out = out "\t"
                pos++
            } else if (e == "u") {
                if (substr(s, pos + 1, 4) !~ /^[0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F]$/) {
                    fail("invalid unicode escape at byte " pos)
                    return 0
                }
                out = out "?"
                pos += 5
            } else {
                fail("invalid escape at byte " pos)
                return 0
            }
        } else {
            if (c < " ") {
                fail("control character in string at byte " pos)
                return 0
            }
            out = out c
            pos++
        }
    }
    fail("unterminated string")
    return 0
}

function parse_number(   c, start) {
    start = pos
    if (substr(s, pos, 1) == "-") {
        pos++
    }
    if (substr(s, pos, 1) !~ /[0-9]/) {
        fail("invalid number at byte " start)
        return 0
    }
    while (substr(s, pos, 1) ~ /[0-9]/) {
        pos++
    }
    if (substr(s, pos, 1) == ".") {
        pos++
        if (substr(s, pos, 1) !~ /[0-9]/) {
            fail("invalid fraction at byte " pos)
            return 0
        }
        while (substr(s, pos, 1) ~ /[0-9]/) {
            pos++
        }
    }
    c = substr(s, pos, 1)
    if (c == "e" || c == "E") {
        pos++
        c = substr(s, pos, 1)
        if (c == "+" || c == "-") {
            pos++
        }
        if (substr(s, pos, 1) !~ /[0-9]/) {
            fail("invalid exponent at byte " pos)
            return 0
        }
        while (substr(s, pos, 1) ~ /[0-9]/) {
            pos++
        }
    }
    rv_num = substr(s, start, pos - start) + 0
    rv_type = "number"
    return 1
}

function parse_value(path, depth,   c, ok) {
    if (depth > 100) {
        fail("JSON nesting too deep")
        return 0
    }
    skipws()
    if (pos > len) {
        fail("unexpected end of JSON")
        return 0
    }
    c = substr(s, pos, 1)
    if (c == "{") {
        return parse_object(path, depth)
    }
    if (c == "[") {
        return parse_array(path, depth)
    }
    if (c == "\"") {
        return parse_string()
    }
    if (c == "-" || c ~ /[0-9]/) {
        return parse_number()
    }
    if (substr(s, pos, 4) == "true") {
        pos += 4
        rv_type = "boolean"
        return 1
    }
    if (substr(s, pos, 5) == "false") {
        pos += 5
        rv_type = "boolean"
        return 1
    }
    if (substr(s, pos, 4) == "null") {
        pos += 4
        rv_type = "null"
        return 1
    }
    fail("unexpected token '" c "' at byte " pos)
    return 0
}

function parse_object(path, depth,   key, child, c) {
    if (substr(s, pos, 1) != "{") {
        fail("expected object at byte " pos)
        return 0
    }
    pos++
    skipws()
    if (substr(s, pos, 1) == "}") {
        pos++
        rv_type = "object"
        return 1
    }
    while (pos <= len) {
        skipws()
        if (!parse_string()) {
            return 0
        }
        key = rv_str
        skipws()
        if (substr(s, pos, 1) != ":") {
            fail("expected ':' at byte " pos)
            return 0
        }
        pos++
        child = (path == "" ? key : path "." key)
        if (!parse_value(child, depth + 1)) {
            return 0
        }
        skipws()
        c = substr(s, pos, 1)
        if (c == ",") {
            pos++
            continue
        }
        if (c == "}") {
            pos++
            rv_type = "object"
            return 1
        }
        fail("expected ',' or '}' at byte " pos)
        return 0
    }
    fail("unterminated object")
    return 0
}

function check_array(path, count,   i) {
    if (path == "MLE.headers") {
        if (count != 6) {
            fail("MLE.headers has " count " entries, expected 6")
        }
        for (i = 0; i < 6; i++) {
            if (hdr_names[path "." i] != exp_hdr[i]) {
                fail("MLE.headers[" i "] is <" hdr_names[path "." i] ">, expected <" exp_hdr[i] ">")
            }
        }
    } else if (path == "MLE.content.0") {
        content0_seen = 1
        content0_rows = count
        if (count != 18) {
            fail("MLE.content[\"0\"] has " count " site rows, expected 18")
        }
    } else if (path ~ /^MLE\.content\.0\.[0-9]+$/) {
        if (count != 6) {
            fail(path " has " count " values, expected 6")
            return
        }
        for (i = 0; i < 6; i++) {
            if (rowvals[i] != rowvals[i]) {
                fail(path " contains a non-finite number")
            }
        }
        if (rowvals[0] < 0 || rowvals[1] < 0 || rowvals[3] < 0 || rowvals[5] < 0) {
            fail(path " contains a negative rate/LRT/branch length")
        }
        if (rowvals[4] < 0 || rowvals[4] > 1) {
            fail(path " p-value out of range: " rowvals[4])
        }
        if (rowvals[0] > 0 || rowvals[1] > 0) {
            positive_seen = 1
        }
    } else if (path ~ /^MLE\.headers\.[0-9]+$/) {
        if (count != 2) {
            fail(path " has " count " fields, expected 2")
        }
    }
}

function parse_array(path, depth,   count, c, isheaderpair, isrow, i) {
    if (substr(s, pos, 1) != "[") {
        fail("expected array at byte " pos)
        return 0
    }
    pos++
    skipws()
    isheaderpair = (path ~ /^MLE\.headers\.[0-9]+$/)
    isrow = (path ~ /^MLE\.content\.0\.[0-9]+$/)
    count = 0
    if (substr(s, pos, 1) == "]") {
        pos++
        rv_type = "array"
        check_array(path, 0)
        return 1
    }
    if (isrow) {
        for (i = 0; i < 6; i++) {
            rowvals[i] = 0
        }
    }
    while (pos <= len) {
        skipws()
        if (!parse_value(path "." count, depth + 1)) {
            return 0
        }
        if (isheaderpair) {
            if (rv_type != "string") {
                fail("header entry " path "." count " is not a string")
                return 0
            }
            if (count == 0) {
                hdr_names[path] = rv_str
            }
        }
        if (isrow) {
            if (rv_type != "number") {
                fail("site row element " path "." count " is not numeric")
                return 0
            }
            if (count < 6) {
                rowvals[count] = rv_num
            }
        }
        count++
        skipws()
        c = substr(s, pos, 1)
        if (c == ",") {
            pos++
            continue
        }
        if (c == "]") {
            pos++
            rv_type = "array"
            check_array(path, count)
            return 1
        }
        fail("expected ',' or ']' at byte " pos)
        return 0
    }
    fail("unterminated array")
    return 0
}

{ s = s $0 "\n" }

END {
    len = length(s)
    pos = 1
    if (len == 0) {
        fail("result file is empty")
    } else if (parse_value("", 0)) {
        skipws()
        if (pos <= len) {
            fail("trailing data at byte " pos)
        }
    }
    if (failed) {
        print "JSON validation error: " errmsg > "/dev/stderr"
        exit 1
    }
    if (!content0_seen) {
        print "JSON validation error: missing MLE.content[\"0\"]" > "/dev/stderr"
        exit 1
    }
    if (content0_rows != 18) {
        print "JSON validation error: expected 18 site rows, found " content0_rows > "/dev/stderr"
        exit 1
    }
    if (!positive_seen) {
        print "JSON validation error: all site estimates are zero" > "/dev/stderr"
        exit 1
    }
}
AWK
}

test_fel_analysis() {
    local out_file result_file rc

    if [[ -z "${WORK_DIR}" ]]; then
        WORK_DIR="$(mktemp -d)"
    fi
    cat > "${WORK_DIR}/mini.fa" <<'EOF'
>A
ATGGCCAGGTACCGTGAGCTGCTGCGGTCCCTGGCCCGGCACCACCTGCTGCGT
>B
ATGGCTAGGTACCGAGAACTGTTGCGATCTTTGGCACGCCACCATCTGCTTCGC
>C
ATGGCCAGGTATCGCGAGCTGCTTCGGTCGCTGGCTCGGCATCACCTGCTGCGC
>D
ATGGCTAGGTATCGTGAGCTGTTGCGTTCCCTTGCTCGCCACCATCTACTGCGT
EOF
    cat > "${WORK_DIR}/mini.nwk" <<'EOF'
((A:0.1,B:0.1):0.05,(C:0.1,D:0.1):0.05);
EOF

    result_file="${WORK_DIR}/fel.json"
    out_file="${WORK_DIR}/fel.out"
    if run_bounded 120 "${out_file}" "${BINARY}" fel \
        --alignment "${WORK_DIR}/mini.fa" \
        --tree "${WORK_DIR}/mini.nwk" \
        --srv No \
        --output "${result_file}"; then
        :
    else
        rc=$?
        if (( rc == 124 )); then
            printf 'FAIL: FEL analysis timed out after 120s: %s\n' "$(<"${out_file}")" >&2
        else
            printf 'FAIL: FEL analysis exited %s: %s\n' "${rc}" "$(<"${out_file}")" >&2
        fi
        return 1
    fi

    if [[ ! -s "${result_file}" ]]; then
        printf 'FAIL: FEL result file missing or empty: %s\n' "${result_file}" >&2
        return 1
    fi

    write_fel_validator
    if ! awk -f "${WORK_DIR}/validate_fel.awk" "${result_file}"; then
        printf 'FAIL: FEL result JSON failed structural validation: %s\n' "${result_file}" >&2
        return 1
    fi

    printf 'PASS: FEL analysis produced JSON with 18 site rows and numeric MLE estimates\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_fel_analysis; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
