#!/bin/bash
# Functional test for the ImageJ 1.54 image.
#
# The image ships the upstream cross-platform distribution at /opt/imagej
# (Dockerfile copies /opt/ImageJ to /opt/imagej) and exposes the CLI entrypoint
# "java -jar /opt/imagej/ij.jar". CI bypasses the image ENTRYPOINT, so this
# test invokes the jar directly in upstream batch (no-GUI) mode with a macro.
#
# Version evidence: the pinned ij154.zip asset in the Dockerfile contains the
# upstream 1.54g build (tag v1.54g), whose jar reports getVersion() == "1.54g".
# The contract/image version is "1.54", so that exact release line maps to the
# exact reported build string; any other reported value is rejected.

set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

JAVA_BIN="java"
IJ_JAR="/opt/imagej/ij.jar"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

ensure_workdir() {
    if [[ -z "${WORK_DIR}" ]]; then
        WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/imagej-test.XXXXXX")"
    fi
}

extract_value() {
    local prefix="$1"
    local text="$2"
    local line value=""

    while IFS= read -r line; do
        if [[ "${line}" == "${prefix}"* ]]; then
            value="${line#"${prefix}"}"
        fi
    done <<< "${text}"
    printf '%s' "${value}"
}

test_version() {
    local macro out rc reported expected

    if ! command -v "${JAVA_BIN}" >/dev/null 2>&1; then
        printf 'FAIL: java not found in PATH\n' >&2
        return 1
    fi
    if [[ ! -r "${IJ_JAR}" ]]; then
        printf 'FAIL: ImageJ jar not readable: %s\n' "${IJ_JAR}" >&2
        return 1
    fi

    ensure_workdir
    macro="${WORK_DIR}/version.ijm"
    printf 'print("IJ_VERSION=" + getVersion());\n' > "${macro}"

    if out="$("${JAVA_BIN}" -jar "${IJ_JAR}" -batch "${macro}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: ImageJ version macro exited %s: %s\n' \
            "${rc}" "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-300)" >&2
        return 1
    fi

    reported="$(extract_value 'IJ_VERSION=' "${out}")"
    if [[ -z "${reported}" ]]; then
        printf 'FAIL: no IJ_VERSION line in ImageJ output: %s\n' \
            "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-300)" >&2
        return 1
    fi

    expected="${EXPECTED_VERSION}"
    case "${expected}" in
        1.54) expected="1.54g" ;;
    esac

    if [[ "${reported}" != "${expected}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> reported=<%s>\n' \
            "${expected}" "${reported}" >&2
        return 1
    fi

    printf 'PASS: exact ImageJ version: %s\n' "${reported}"
}

test_image_processing_and_save() {
    local macro tiff out rc result fileinfo magic
    local expected_result="255,0"

    if ! command -v "${JAVA_BIN}" >/dev/null 2>&1; then
        printf 'FAIL: java not found in PATH\n' >&2
        return 1
    fi
    if [[ ! -r "${IJ_JAR}" ]]; then
        printf 'FAIL: ImageJ jar not readable: %s\n' "${IJ_JAR}" >&2
        return 1
    fi

    ensure_workdir
    macro="${WORK_DIR}/probe.ijm"
    tiff="${WORK_DIR}/probe-out.tif"

    cat > "${macro}" <<MACRO
newImage("Probe", "8-bit black", 16, 16, 1);
setColor(255);
fillRect(4, 4, 8, 8);
center = getPixel(5, 5);
corner = getPixel(0, 0);
saveAs("Tiff", "${tiff}");
close();
exists = File.exists("${tiff}");
length = File.length("${tiff}");
print("PROBE_RESULT=" + center + "," + corner);
print("PROBE_FILE=" + exists + "," + length);
MACRO

    if out="$("${JAVA_BIN}" -jar "${IJ_JAR}" -batch "${macro}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: ImageJ probe macro exited %s: %s\n' \
            "${rc}" "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-300)" >&2
        return 1
    fi

    result="$(extract_value 'PROBE_RESULT=' "${out}")"
    if [[ -z "${result}" ]]; then
        printf 'FAIL: no PROBE_RESULT line in ImageJ output: %s\n' \
            "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-300)" >&2
        return 1
    fi
    if [[ "${result}" != "${expected_result}" ]]; then
        printf 'FAIL: image processing result mismatch: expected=<%s> actual=<%s>\n' \
            "${expected_result}" "${result}" >&2
        return 1
    fi

    fileinfo="$(extract_value 'PROBE_FILE=' "${out}")"
    if [[ "${fileinfo}" != "1,416" ]]; then
        printf 'FAIL: ImageJ did not report the expected 16x16 TIFF file: <%s>\n' \
            "${fileinfo}" >&2
        return 1
    fi
    if [[ ! -s "${tiff}" ]]; then
        printf 'FAIL: saved TIFF file missing or empty: %s\n' "${tiff}" >&2
        return 1
    fi
    if ! IFS= read -r -n 2 magic < "${tiff}"; then
        printf 'FAIL: could not read TIFF header from %s\n' "${tiff}" >&2
        return 1
    fi
    if [[ "${magic}" != "II" && "${magic}" != "MM" ]]; then
        printf 'FAIL: saved file is not a TIFF (header=<%s>)\n' "${magic}" >&2
        return 1
    fi

    printf 'PASS: ImageJ created, filled, measured and saved a 16x16 TIFF (pixels=%s, bytes=%s)\n' \
        "${result}" "${fileinfo}"
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_image_processing_and_save; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
