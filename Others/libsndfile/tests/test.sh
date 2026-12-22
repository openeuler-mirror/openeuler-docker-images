#!/bin/bash
set -o pipefail

if [[ -z "${EXPECTED_VERSION:-}" ]]; then
    printf 'FAIL: EXPECTED_VERSION is required\n' >&2
    exit 1
fi

WORKDIR=""
cleanup() {
    if [[ -n "${WORKDIR}" && -d "${WORKDIR}" ]]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output

    if ! command -v pkg-config >/dev/null 2>&1; then
        printf 'FAIL: pkg-config not found in image\n' >&2
        return 1
    fi

    if output="$(pkg-config --modversion sndfile 2>&1)"; then
        :
    else
        local rc=$?
        printf 'FAIL: pkg-config --modversion sndfile exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: pkg-config version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    local cli_output cli_rc
    cli_output="$(sndfile-info --help 2>&1)"
    cli_rc=$?
    if [[ ${cli_rc} -ne 1 ]]; then
        printf 'FAIL: sndfile-info --help exited %s (expected 1): %s\n' \
            "${cli_rc}" "${cli_output}" >&2
        return 1
    fi
    if ! printf '%s\n' "${cli_output}" | grep -Fxq "Using libsndfile-${EXPECTED_VERSION}."; then
        printf 'FAIL: sndfile-info does not report libsndfile-%s\n' "${EXPECTED_VERSION}" >&2
        printf 'actual output:\n%s\n' "${cli_output}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

test_core_function() {
    if ! WORKDIR="$(mktemp -d /tmp/libsndfile-test.XXXXXX)"; then
        printf 'FAIL: cannot create temporary directory\n' >&2
        return 1
    fi

    cat > "${WORKDIR}/example.c" <<'EOF'
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sndfile.h>

#define FRAMES 100
#define RATE 8000
#define CHANNELS 1

static int do_write(const char *path)
{
    SF_INFO info;
    SNDFILE *file;
    short data[FRAMES];
    int i;
    sf_count_t written;

    memset(&info, 0, sizeof(info));
    info.samplerate = RATE;
    info.channels = CHANNELS;
    info.format = SF_FORMAT_WAV | SF_FORMAT_PCM_24;

    file = sf_open(path, SFM_WRITE, &info);
    if (file == NULL) {
        fprintf(stderr, "sf_open write failed: %s\n", sf_strerror(NULL));
        return 1;
    }

    for (i = 0; i < FRAMES; i++)
        data[i] = (short)(i * 100);

    written = sf_writef_short(file, data, FRAMES);
    if (sf_close(file) != 0) {
        fprintf(stderr, "sf_close write failed: %s\n", sf_strerror(NULL));
        return 1;
    }

    if (written != FRAMES) {
        fprintf(stderr, "short write: %lld\n", (long long)written);
        return 1;
    }

    printf("WROTE=%lld\n", (long long)written);
    return 0;
}

static int parse_container(const char *name)
{
    if (strcmp(name, "wav") == 0)
        return SF_FORMAT_WAV;
    if (strcmp(name, "aiff") == 0)
        return SF_FORMAT_AIFF;
    return 0;
}

static int parse_subtype(const char *name)
{
    if (strcmp(name, "pcm16") == 0)
        return SF_FORMAT_PCM_16;
    if (strcmp(name, "pcm24") == 0)
        return SF_FORMAT_PCM_24;
    return 0;
}

static int do_verify(const char *path, const char *container, const char *subtype)
{
    SF_INFO info;
    SNDFILE *file;
    short data[FRAMES];
    int i;
    int expected_container = parse_container(container);
    int expected_subtype = parse_subtype(subtype);
    sf_count_t got;

    if (expected_container == 0 || expected_subtype == 0) {
        fprintf(stderr, "unknown expected format: %s/%s\n", container, subtype);
        return 2;
    }

    memset(&info, 0, sizeof(info));
    file = sf_open(path, SFM_READ, &info);
    if (file == NULL) {
        fprintf(stderr, "sf_open read failed for %s: %s\n", path, sf_strerror(NULL));
        return 1;
    }

    if (info.samplerate != RATE) {
        fprintf(stderr, "sample rate mismatch: expected=%d actual=%d\n", RATE, info.samplerate);
        sf_close(file);
        return 1;
    }
    if (info.channels != CHANNELS) {
        fprintf(stderr, "channel mismatch: expected=%d actual=%d\n", CHANNELS, info.channels);
        sf_close(file);
        return 1;
    }
    if (info.frames != FRAMES) {
        fprintf(stderr, "frame count mismatch: expected=%d actual=%lld\n",
                FRAMES, (long long)info.frames);
        sf_close(file);
        return 1;
    }
    if ((info.format & SF_FORMAT_TYPEMASK) != expected_container) {
        fprintf(stderr, "container mismatch: expected=0x%X actual=0x%X\n",
                expected_container, info.format & SF_FORMAT_TYPEMASK);
        sf_close(file);
        return 1;
    }
    if ((info.format & SF_FORMAT_SUBMASK) != expected_subtype) {
        fprintf(stderr, "subtype mismatch: expected=0x%X actual=0x%X\n",
                expected_subtype, info.format & SF_FORMAT_SUBMASK);
        sf_close(file);
        return 1;
    }

    memset(data, 0, sizeof(data));
    got = sf_readf_short(file, data, FRAMES);
    sf_close(file);

    if (got != FRAMES) {
        fprintf(stderr, "short read: expected=%d actual=%lld\n",
                FRAMES, (long long)got);
        return 1;
    }

    for (i = 0; i < FRAMES; i++) {
        short expected = (short)(i * 100);
        if (data[i] != expected) {
            fprintf(stderr, "sample %d mismatch: expected=%d actual=%d\n",
                    i, (int)expected, (int)data[i]);
            return 1;
        }
    }

    printf("VERIFIED=%s:%s\n", container, subtype);
    return 0;
}

int main(int argc, char **argv)
{
    if (argc == 3 && strcmp(argv[1], "write") == 0)
        return do_write(argv[2]);
    if (argc == 5 && strcmp(argv[1], "verify") == 0)
        return do_verify(argv[2], argv[3], argv[4]);

    fprintf(stderr, "usage: %s write <output.wav> | verify <file> <wav|aiff> <pcm16|pcm24>\n", argv[0]);
    return 2;
}
EOF

    local cflags libs output rc
    if ! cflags="$(pkg-config --cflags sndfile 2>&1)"; then
        printf 'FAIL: pkg-config --cflags sndfile failed: %s\n' "${cflags}" >&2
        return 1
    fi
    if ! libs="$(pkg-config --libs sndfile 2>&1)"; then
        printf 'FAIL: pkg-config --libs sndfile failed: %s\n' "${libs}" >&2
        return 1
    fi

    if output="$(gcc ${cflags} "${WORKDIR}/example.c" -o "${WORKDIR}/example" ${libs} 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: compiling libsndfile program exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if output="$("${WORKDIR}/example" write "${WORKDIR}/example.wav" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: writing WAV via libsndfile exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi
    if [[ "${output}" != "WROTE=100" ]]; then
        printf 'FAIL: unexpected write result: expected=<WROTE=100> actual=<%s>\n' "${output}" >&2
        return 1
    fi

    if output="$("${WORKDIR}/example" verify "${WORKDIR}/example.wav" wav pcm24 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: read-back verification of WAV failed (%s): %s\n' "${rc}" "${output}" >&2
        return 1
    fi
    if [[ "${output}" != "VERIFIED=wav:pcm24" ]]; then
        printf 'FAIL: unexpected WAV verify result: actual=<%s>\n' "${output}" >&2
        return 1
    fi

    if output="$(sndfile-info "${WORKDIR}/example.wav" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: sndfile-info on WAV exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi
    if printf '%s\n' "${output}" | grep -Fq "Error"; then
        printf 'FAIL: sndfile-info reported error for WAV: %s\n' "${output}" >&2
        return 1
    fi
    if ! printf '%s\n' "${output}" | grep -Fxq "Sample Rate : 8000"; then
        printf 'FAIL: WAV sample rate mismatch in sndfile-info: %s\n' "${output}" >&2
        return 1
    fi
    if ! printf '%s\n' "${output}" | grep -Fxq "Frames      : 100"; then
        printf 'FAIL: WAV frame count mismatch in sndfile-info: %s\n' "${output}" >&2
        return 1
    fi
    if ! printf '%s\n' "${output}" | grep -Fxq "Channels    : 1"; then
        printf 'FAIL: WAV channel count mismatch in sndfile-info: %s\n' "${output}" >&2
        return 1
    fi
    if ! printf '%s\n' "${output}" | grep -Fxq "Format      : 0x00010003"; then
        printf 'FAIL: WAV format/subtype mismatch in sndfile-info (expected WAV PCM_24): %s\n' "${output}" >&2
        return 1
    fi

    if output="$(sndfile-convert -pcm16 "${WORKDIR}/example.wav" "${WORKDIR}/example.aiff" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: sndfile-convert WAV to AIFF exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi
    if [[ ! -s "${WORKDIR}/example.aiff" ]]; then
        printf 'FAIL: converted AIFF file is missing or empty\n' >&2
        return 1
    fi

    if output="$("${WORKDIR}/example" verify "${WORKDIR}/example.aiff" aiff pcm16 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: read-back verification of AIFF failed (%s): %s\n' "${rc}" "${output}" >&2
        return 1
    fi
    if [[ "${output}" != "VERIFIED=aiff:pcm16" ]]; then
        printf 'FAIL: unexpected AIFF verify result: actual=<%s>\n' "${output}" >&2
        return 1
    fi

    if output="$(sndfile-info "${WORKDIR}/example.aiff" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: sndfile-info on AIFF exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi
    if printf '%s\n' "${output}" | grep -Fq "Error"; then
        printf 'FAIL: sndfile-info reported error for AIFF: %s\n' "${output}" >&2
        return 1
    fi
    if ! printf '%s\n' "${output}" | grep -Fxq "Sample Rate : 8000" \
       || ! printf '%s\n' "${output}" | grep -Fxq "Frames      : 100" \
       || ! printf '%s\n' "${output}" | grep -Fxq "Channels    : 1"; then
        printf 'FAIL: converted AIFF metadata mismatch: %s\n' "${output}" >&2
        return 1
    fi
    if ! printf '%s\n' "${output}" | grep -Fxq "Format      : 0x00020002"; then
        printf 'FAIL: AIFF format/subtype mismatch in sndfile-info (expected AIFF PCM_16): %s\n' "${output}" >&2
        return 1
    fi

    if output="$(sndfile-cmp "${WORKDIR}/example.wav" "${WORKDIR}/example.aiff" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: sndfile-cmp reported PCM mismatch (%s): %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    printf 'PASS: core function: libsndfile write, PCM read-back, inspect, PCM24-to-PCM16 AIFF convert, compare\n'
}

main() {
    local failures=0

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
