#!/bin/bash
# KunpengTest: version-evidence=upstream
# KunpengTest functional test for diskann.
#
# CI executes this file inside the image under test with --entrypoint bash and
# the script directory mounted read-only at /tmp/eptest. Injected env vars:
# EXPECTED_VERSION (image version dir name), DOCKER_NAMESPACE, DOCKER_PACKAGE,
# DOCKER_TAG, DOCKER_IMAGE.
#
# The image ships the DiskANN3 Rust CLI tools (diskann-benchmark,
# random_data_generator, subsample_bin, ...) copied into /usr/local/bin. None of
# these tools expose a --version flag, and the workspace crate version embedded
# at build time does not correspond to the image version tag (e.g. the
# diskann-garnet-v9.0.0 tag carries workspace version 0.61.0). Version is
# therefore NOT asserted here; the pipeline verifies the version against the
# upstream tag/commit evidence (see image-info.yml upstream.version_url). We
# only assert real functional behavior of the shipped CLI tools.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BENCHMARK_BIN="diskann-benchmark"
RANDOM_DATA_BIN="random_data_generator"
SUBSAMPLE_BIN="subsample_bin"

WORKDIR=""

cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

find_bin() {
    local name="$1" p
    command -v "${name}" 2>/dev/null && return 0
    for p in /usr/local/bin/"${name}" /usr/bin/"${name}" /bin/"${name}"; do
        if [ -x "${p}" ]; then
            printf '%s\n' "${p}"
            return 0
        fi
    done
    return 1
}

test_help() {
    local bin out
    bin="$(find_bin "${BENCHMARK_BIN}")" || {
        printf 'FATAL: %s not found in image\n' "${BENCHMARK_BIN}"
        return 1
    }
    out="$("${bin}" --help 2>&1 || true)"
    if printf '%s\n' "${out}" | grep -q '^Usage:'; then
        printf 'PASS: %s --help prints usage\n' "${BENCHMARK_BIN}"
        return 0
    fi
    printf 'FAIL: %s --help did not print usage text\n' "${BENCHMARK_BIN}"
    return 1
}

test_random_data_roundtrip() {
    local gen_bin sub_bin base_file sample_file out size
    gen_bin="$(find_bin "${RANDOM_DATA_BIN}")" || {
        printf 'FATAL: %s not found in image\n' "${RANDOM_DATA_BIN}"
        return 1
    }
    sub_bin="$(find_bin "${SUBSAMPLE_BIN}")" || {
        printf 'FATAL: %s not found in image\n' "${SUBSAMPLE_BIN}"
        return 1
    }

    WORKDIR="$(mktemp -d)"
    base_file="${WORKDIR}/base.fbin"
    sample_file="${WORKDIR}/sample.fbin"

    # Generate 100 float32 vectors of dimension 8 (radius 150 around a sphere).
    # The DiskANN binary format is an 8-byte header (npoints u32, ndims u32)
    # followed by npoints*ndims*sizeof(float) bytes.
    out="$("${gen_bin}" --data-type float --output-file "${base_file}" --ndims 8 --npts 100 --norm 150 2>&1 || true)"
    if ! printf '%s\n' "${out}" | grep -q 'Successfully generated random data'; then
        printf 'FAIL: %s did not report success (got: %s)\n' "${RANDOM_DATA_BIN}" "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-200)"
        return 1
    fi

    size="$(wc -c < "${base_file}" 2>/dev/null || true)"
    if [ "${size}" -ne 3208 ]; then
        printf 'FAIL: generated data file has unexpected size %s (expected 3208 = 8 + 100*8*4)\n' "${size}"
        return 1
    fi

    # Round-trip: read the generated dataset back and subsample every point.
    # subsample_bin parses the header and reports npts/dims, proving the data
    # written by random_data_generator is a valid DiskANN binary dataset.
    out="$("${sub_bin}" --data-type float --base-bin-file "${base_file}" --sampled-output-file "${sample_file}" --sampling-probability 1.0 --random-seed 1 2>&1 || true)"
    if ! printf '%s\n' "${out}" | grep -q 'with 100 points of dimension 8'; then
        printf 'FAIL: %s could not read back generated dataset (got: %s)\n' "${SUBSAMPLE_BIN}" "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-200)"
        return 1
    fi
    if [ ! -s "${sample_file}" ]; then
        printf 'FAIL: %s did not produce a non-empty sampled output file\n' "${SUBSAMPLE_BIN}"
        return 1
    fi

    printf 'PASS: random data generated (100 x 8 float32) and subsampled back\n'
    return 0
}

main() {
    local failures=0
    test_help                || failures=$((failures + 1))
    test_random_data_roundtrip || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"
