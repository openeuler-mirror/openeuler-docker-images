#!/bin/bash
# KunpengTest: version-evidence=upstream
# Functional test for the openEuler edk2 image (TianoCore EDK II build environment).
#
# CI runs this script inside the image under test with --entrypoint bash and the
# script directory mounted read-only at /tmp/eptest. Injected env vars:
# EXPECTED_VERSION, DOCKER_NAMESPACE, DOCKER_PACKAGE, DOCKER_TAG, DOCKER_IMAGE.
#
# edk2 does not expose a semantic --version for the SDK. Its immutable release
# identifier on tianocore/edk2 is the git ref "edk2-stable<YYYYMM>" (the same
# ref the Dockerfile clones). We verify the checkout points at that upstream ref
# and leave the semantic version evidence to the pipeline (upstream tag/commit).
# Functional coverage builds a real UEFI application (HelloWorld) and checks the
# produced PE/COFF .efi image.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

EDK2_ROOT="/opt/edk2"
PLATFORM_DSC="MdeModulePkg/MdeModulePkg.dsc"
HELLO_INF="MdeModulePkg/Application/HelloWorld/HelloWorld.inf"

target_arch() {
    case "$(uname -m)" in
        x86_64|amd64) printf 'X64\n' ;;
        aarch64|arm64) printf 'AARCH64\n' ;;
        *) return 1 ;;
    esac
}

test_source_version() {
    local head ref
    if [ ! -d "${EDK2_ROOT}/.git" ]; then
        printf 'FAIL: edk2 git checkout missing at %s\n' "${EDK2_ROOT}"
        return 1
    fi
    head="$(git -C "${EDK2_ROOT}" rev-parse HEAD 2>/dev/null || true)"
    ref="$(git -C "${EDK2_ROOT}" rev-parse "edk2-stable${EXPECTED_VERSION}^{commit}" 2>/dev/null || true)"
    if [ -n "${head}" ] && [ -n "${ref}" ] && [ "${head}" = "${ref}" ]; then
        printf 'PASS: checkout matches upstream release ref edk2-stable%s\n' "${EXPECTED_VERSION}"
        return 0
    fi
    printf 'FAIL: expected checkout at edk2-stable%s (ref=%s, HEAD=%s)\n' \
        "${EXPECTED_VERSION}" "${ref:-<missing>}" "${head:-<missing>}"
    return 1
}

test_base_tools() {
    local genfw="${EDK2_ROOT}/BaseTools/Source/C/bin/GenFw"
    if [ -x "${genfw}" ]; then
        printf 'PASS: BaseTools C toolchain built (GenFw executable)\n'
        return 0
    fi
    printf 'FAIL: BaseTools build output missing: %s\n' "${genfw}"
    return 1
}

test_build_hello_world() {
    local arch efi out rc
    arch="$(target_arch)" || {
        printf 'FAIL: unsupported build host architecture: %s\n' "$(uname -m)"
        return 1
    }

    if ! cd "${EDK2_ROOT}" 2>/dev/null; then
        printf 'FAIL: cannot enter %s\n' "${EDK2_ROOT}"
        return 1
    fi

    # The Conf directory is not part of the source tree; create it so that
    # edksetup.sh can install the tools_def/build_rule/target configuration.
    mkdir -p "${EDK2_ROOT}/Conf" || {
        printf 'FAIL: cannot create %s/Conf\n' "${EDK2_ROOT}"
        return 1
    }

    unset WORKSPACE EDK_TOOLS_PATH PACKAGES_PATH CONF_PATH 2>/dev/null || true
    if ! . ./edksetup.sh >/dev/null 2>&1; then
        printf 'FAIL: edksetup.sh environment setup failed\n'
        return 1
    fi

    efi="${EDK2_ROOT}/Build/MdeModule/DEBUG_GCCNOLTO/${arch}/HelloWorld.efi"

    if ! out="$(build -p "${PLATFORM_DSC}" -m "${HELLO_INF}" -a "${arch}" -b DEBUG -t GCCNOLTO 2>&1)"; then
        rc=$?
        printf 'FAIL: edk2 build exited %d: %s\n' "${rc}" "$(printf '%s' "${out}" | tail -n 3 | tr '\n' ' ')"
        return 1
    fi

    if [ ! -s "${efi}" ]; then
        printf 'FAIL: expected EFI image not produced: %s\n' "${efi}"
        return 1
    fi

    if [ "$(head -c 2 "${efi}" 2>/dev/null)" != "MZ" ]; then
        printf 'FAIL: %s is not a valid PE/COFF image (missing MZ header)\n' "${efi}"
        return 1
    fi

    printf 'PASS: built UEFI HelloWorld application: %s\n' "${efi}"
    return 0
}

main() {
    local failures=0
    test_source_version    || failures=$((failures + 1))
    test_base_tools        || failures=$((failures + 1))
    test_build_hello_world || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %d failure(s)\n' "${failures}"
    return 1
}

main "$@"