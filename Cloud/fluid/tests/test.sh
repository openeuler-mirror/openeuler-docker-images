#!/bin/bash
# KunpengTest: version-evidence=upstream
#
# Fluid 1.0.8 is compiled from the upstream tag without -ldflags version
# injection (see Cloud/fluid/1.0.8/24.03-lts-sp4/Dockerfile), so the in-image
# `version --short` output is the placeholder "0.0.0+unknown", not the
# semantic release version. The pipeline verifies the semantic version against
# upstream tag v1.0.8; this script does not invent an EXPECTED_VERSION
# comparison from that placeholder.
#
# The Dockerfile builds four binaries. dataset-controller is skipped on
# purpose: in this v1.0.8 build its cmd/dataset/app package init terminates the
# process with exit status 1 before any subcommand (including `version`) can
# run, so it exposes no reliable command-level behaviour to assert. The other
# three binaries are tested through their real version, completion and flag
# validation paths; no Kubernetes cluster is available inside the test
# container, so controller reconciliation cannot be exercised here.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORKDIR=""

cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

ensure_workdir() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        return 0
    fi
    WORKDIR="$(mktemp -d)" || {
        printf 'DIAG: could not create a temporary directory\n' >&2
        return 1
    }
    return 0
}

expected_platform() {
    case "$(uname -m)" in
        x86_64|amd64)  printf 'linux/amd64\n' ;;
        aarch64|arm64) printf 'linux/arm64\n' ;;
        *) return 1 ;;
    esac
}

verify_version_output() {
    local bin="$1" short full token plat

    command -v "${bin}" >/dev/null 2>&1 || {
        printf 'DIAG: %s not found in PATH\n' "${bin}" >&2
        return 1
    }

    short="$("${bin}" version --short 2>/dev/null)" || {
        printf 'DIAG: %s version --short failed\n' "${bin}" >&2
        return 1
    }
    short="${short%$'\n'}"
    case "${short}" in
        "version: "*) ;;
        *) printf 'DIAG: %s short version has unexpected format: <%s>\n' "${bin}" "${short}" >&2
           return 1 ;;
    esac
    token="${short#version: }"
    if [ -z "${token}" ]; then
        printf 'DIAG: %s short version token is empty\n' "${bin}" >&2
        return 1
    fi
    case "${token}" in
        *[[:space:]]*) printf 'DIAG: %s short version token contains whitespace: <%s>\n' "${bin}" "${token}" >&2
                       return 1 ;;
    esac

    full="$("${bin}" version 2>/dev/null)" || {
        printf 'DIAG: %s version failed\n' "${bin}" >&2
        return 1
    }
    printf '%s\n' "${full}" | grep -q '^  BuildDate: ' || {
        printf 'DIAG: %s full version has no BuildDate line\n' "${bin}" >&2
        return 1
    }
    printf '%s\n' "${full}" | grep -q '^  GoVersion: go' || {
        printf 'DIAG: %s full version has no GoVersion line\n' "${bin}" >&2
        return 1
    }
    printf '%s\n' "${full}" | grep -q '^  Compiler: gc$' || {
        printf 'DIAG: %s full version does not report Compiler: gc\n' "${bin}" >&2
        return 1
    }
    if plat="$(expected_platform)"; then
        printf '%s\n' "${full}" | grep -q "^  Platform: ${plat}$" || {
            printf 'DIAG: %s full version platform is not %s\n' "${bin}" "${plat}" >&2
            return 1
        }
    fi

    return 0
}

test_fluidapp_version() {
    if verify_version_output "fluidapp-controller"; then
        printf 'PASS: fluidapp-controller version output has the expected format and build metadata\n'
        return 0
    fi
    printf 'FAIL: fluidapp-controller version output check failed\n'
    return 1
}

test_webhook_version() {
    if verify_version_output "fluid-webhook"; then
        printf 'PASS: fluid-webhook version output has the expected format and build metadata\n'
        return 0
    fi
    printf 'FAIL: fluid-webhook version output check failed\n'
    return 1
}

test_csi_version() {
    if verify_version_output "fluid-csi"; then
        printf 'PASS: fluid-csi version output has the expected format and build metadata\n'
        return 0
    fi
    printf 'FAIL: fluid-csi version output check failed\n'
    return 1
}

test_version_consistency() {
    local bin tok first="" failures=0

    for bin in fluidapp-controller fluid-webhook fluid-csi; do
        if ! command -v "${bin}" >/dev/null 2>&1; then
            printf 'DIAG: %s not found in PATH\n' "${bin}" >&2
            failures=$((failures + 1))
            continue
        fi
        tok="$("${bin}" version --short 2>/dev/null)" || {
            printf 'DIAG: %s version --short failed\n' "${bin}" >&2
            failures=$((failures + 1))
            continue
        }
        tok="${tok%$'\n'}"
        case "${tok}" in
            "version: "*) tok="${tok#version: }" ;;
            *) printf 'DIAG: %s short version has unexpected format: <%s>\n' "${bin}" "${tok}" >&2
               failures=$((failures + 1))
               continue ;;
        esac
        if [ -z "${first}" ]; then
            first="${tok}"
        elif [ "${tok}" != "${first}" ]; then
            printf 'DIAG: %s reports build version <%s>, earlier binaries report <%s>\n' \
                "${bin}" "${tok}" "${first}" >&2
            failures=$((failures + 1))
        fi
    done

    if [ -z "${first}" ] || [ "${failures}" -ne 0 ]; then
        printf 'FAIL: built controllers do not share one consistent build version string\n'
        return 1
    fi
    printf 'PASS: all built controllers report the same in-image build version <%s>\n' "${first}"
    return 0
}

test_completion_scripts() {
    local bin out file failures=0

    ensure_workdir || {
        printf 'FAIL: could not prepare a temporary directory for completion checks\n'
        return 1
    }

    for bin in fluidapp-controller fluid-webhook fluid-csi; do
        if ! command -v "${bin}" >/dev/null 2>&1; then
            printf 'DIAG: %s not found in PATH\n' "${bin}" >&2
            failures=$((failures + 1))
            continue
        fi
        out="$("${bin}" completion bash 2>/dev/null)" || {
            printf 'DIAG: %s completion bash failed\n' "${bin}" >&2
            failures=$((failures + 1))
            continue
        }
        if [ -z "${out}" ]; then
            printf 'DIAG: %s completion bash produced no output\n' "${bin}" >&2
            failures=$((failures + 1))
            continue
        fi
        if ! printf '%s\n' "${out}" | grep -Fq "complete" || \
           ! printf '%s\n' "${out}" | grep -Fq "__start_${bin}" || \
           ! printf '%s\n' "${out}" | grep -q "complete .* ${bin}$"; then
            printf 'DIAG: %s completion script does not register completion for %s\n' "${bin}" "${bin}" >&2
            failures=$((failures + 1))
            continue
        fi
        file="${WORKDIR}/${bin}.bash"
        printf '%s\n' "${out}" > "${file}" || {
            printf 'DIAG: could not write completion script for %s\n' "${bin}" >&2
            failures=$((failures + 1))
            continue
        }
        if ! bash -n "${file}"; then
            printf 'DIAG: generated completion script for %s is not valid bash\n' "${bin}" >&2
            failures=$((failures + 1))
        fi
    done

    if [ "${failures}" -ne 0 ]; then
        printf 'FAIL: generated bash completion scripts are not valid for every built controller\n'
        return 1
    fi
    printf 'PASS: every built controller generates a syntactically valid bash completion script\n'
    return 0
}

test_csi_required_flags() {
    local err rc

    ensure_workdir || {
        printf 'FAIL: could not prepare a temporary directory for fluid-csi flag checks\n'
        return 1
    }
    err="${WORKDIR}/fluid-csi-start.err"

    if ! command -v fluid-csi >/dev/null 2>&1; then
        printf 'FAIL: fluid-csi not found in PATH\n'
        return 1
    fi

    fluid-csi start </dev/null >/dev/null 2>"${err}"
    rc=$?
    if [ "${rc}" -eq 0 ]; then
        printf 'FAIL: fluid-csi start without required flags unexpectedly succeeded\n'
        return 1
    fi
    if ! grep -q 'required flag(s)' "${err}"; then
        printf 'FAIL: fluid-csi start did not report missing required flags\n'
        return 1
    fi
    if ! grep -q '"nodeid"' "${err}" || ! grep -q '"endpoint"' "${err}"; then
        printf 'FAIL: fluid-csi start did not name both required flags nodeid and endpoint\n'
        return 1
    fi

    printf 'PASS: fluid-csi start enforces its required nodeid and endpoint flags\n'
    return 0
}

test_start_flag_validation() {
    local bin err rc failures=0

    ensure_workdir || {
        printf 'FAIL: could not prepare a temporary directory for start flag checks\n'
        return 1
    }

    for bin in fluidapp-controller fluid-webhook; do
        if ! command -v "${bin}" >/dev/null 2>&1; then
            printf 'DIAG: %s not found in PATH\n' "${bin}" >&2
            failures=$((failures + 1))
            continue
        fi
        err="${WORKDIR}/${bin}-bogus-flag.err"
        "${bin}" start --bogus-flag </dev/null >/dev/null 2>"${err}"
        rc=$?
        if [ "${rc}" -eq 0 ]; then
            printf 'DIAG: %s start accepted an unknown flag\n' "${bin}" >&2
            failures=$((failures + 1))
            continue
        fi
        if ! grep -q 'unknown flag: --bogus-flag' "${err}"; then
            printf 'DIAG: %s start did not reject --bogus-flag with the expected error\n' "${bin}" >&2
            failures=$((failures + 1))
        fi
    done

    if [ "${failures}" -ne 0 ]; then
        printf 'FAIL: controller start commands did not reject an unknown flag\n'
        return 1
    fi
    printf 'PASS: fluidapp-controller and fluid-webhook start commands reject unknown flags\n'
    return 0
}

main() {
    local failures=0

    test_fluidapp_version        || failures=$((failures + 1))
    test_webhook_version         || failures=$((failures + 1))
    test_csi_version             || failures=$((failures + 1))
    test_version_consistency     || failures=$((failures + 1))
    test_completion_scripts      || failures=$((failures + 1))
    test_csi_required_flags      || failures=$((failures + 1))
    test_start_flag_validation   || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
    return 1
}

main "$@"
