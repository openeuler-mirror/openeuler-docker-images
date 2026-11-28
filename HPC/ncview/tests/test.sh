#!/bin/bash
# KunpengTest functional test for ncview (NetCDF visual browser).
#
# CI executes this file inside the image under test with --entrypoint bash and
# the script directory mounted read-only at /tmp/eptest. Injected env vars:
# EXPECTED_VERSION (image version dir name), DOCKER_NAMESPACE, DOCKER_PACKAGE,
# DOCKER_TAG, DOCKER_IMAGE.
#
# ncview is an X11 GUI viewer for NetCDF files. The Dockerfile builds it from a
# pinned git commit with --prefix=/usr/local (binary installed as
# /usr/local/bin/ncview) and leaves the cloned source tree at /ncview with its
# .git metadata intact. The version directories under HPC/ncview are short
# commit hashes (e.g. fbf1aec), so EXPECTED_VERSION is the pinned source commit
# rather than ncview's upstream semantic version ("2.1.2"). ncview has no
# --version flag: the authoritative in-image version is the checked-out commit.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

NCVIEW_BIN="/usr/local/bin/ncview"
SOURCE_DIR="/ncview"

test_version() {
    local head short

    if [ ! -x "${NCVIEW_BIN}" ]; then
        printf 'FAIL: ncview binary missing or not executable at %s\n' "${NCVIEW_BIN}"
        return 1
    fi

    # The Dockerfile runs `git clone ... && cd ncview && git checkout <commit>`
    # into /ncview without removing .git, so the checked-out commit is the
    # authoritative version identifier for this image.
    head=""
    if command -v git >/dev/null 2>&1 && [ -d "${SOURCE_DIR}/.git" ]; then
        head="$(git -C "${SOURCE_DIR}" rev-parse HEAD 2>/dev/null || true)"
    fi
    if [ -n "${head}" ]; then
        short="${head:0:${#EXPECTED_VERSION}}"
        if [ "${head}" = "${EXPECTED_VERSION}" ] || [ "${short}" = "${EXPECTED_VERSION}" ]; then
            printf 'PASS: source commit matches image version %s\n' "${EXPECTED_VERSION}"
            return 0
        fi
    fi

    printf 'FAIL: version mismatch: expected=<%s> commit=<%s>\n' \
        "${EXPECTED_VERSION}" "${head:-<none>}"
    return 1
}

test_startup_banner() {
    local out

    # ncview is a graphical program, but main() prints its startup banner
    # (PROGRAM_ID and the disclaimer, via print_disclaimer) to stderr from
    # initialize_misc() BEFORE the X toolkit opens a display in x_parse_args.
    # The banner is therefore observable without an X server.
    out="$( "${NCVIEW_BIN}" 2>&1 || true )"

    if [ -z "${out}" ]; then
        printf 'FAIL: ncview produced no output\n'
        return 1
    fi
    if [ "${out}" = "${out#*David W. Pierce}" ]; then
        printf 'FAIL: ncview startup banner (author line) not found in output\n'
        return 1
    fi
    if [ "${out}" = "${out#*ABSOLUTELY NO WARRANTY}" ]; then
        printf 'FAIL: ncview disclaimer not found in output\n'
        return 1
    fi

    printf 'PASS: ncview prints its startup banner and disclaimer\n'
}

main() {
    local failures=0

    test_version        || failures=$((failures + 1))
    test_startup_banner || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi

    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"