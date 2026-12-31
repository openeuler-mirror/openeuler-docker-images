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
    local output rc err_file

    if ! command -v python3 >/dev/null 2>&1; then
        printf 'FAIL: python3 not found in image\n' >&2
        return 1
    fi

    err_file="${WORK_DIR}/version.err"
    if output="$(python3 -c 'import obspy; print(obspy.__version__)' 2>"${err_file}")"; then
        :
    else
        rc=$?
        printf 'FAIL: obspy version command exited %s: %s\n' \
            "${rc}" "$(<"${err_file}")" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s> stderr=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" "$(<"${err_file}")" >&2
        return 1
    fi

    printf 'PASS: exact obspy version: %s\n' "${output}"
}

test_mseed_roundtrip() {
    local output rc mseed_file err_file

    mseed_file="${WORK_DIR}/roundtrip.mseed"
    err_file="${WORK_DIR}/mseed.err"

    if output="$(python3 -c '
import sys
import numpy as np
from obspy import Stream, Trace, UTCDateTime, read

path = sys.argv[1]
data = np.arange(100, dtype=np.int32)
tr = Trace(data=data)
tr.stats.network = "OE"
tr.stats.station = "TEST"
tr.stats.location = ""
tr.stats.channel = "BHZ"
tr.stats.starttime = UTCDateTime(2024, 1, 1, 0, 0, 0)
tr.stats.sampling_rate = 20.0
st = Stream([tr])
st.write(path, format="MSEED")
st2 = read(path, format="MSEED")
if len(st2) != 1:
    raise AssertionError("expected 1 trace, got %d" % len(st2))
tr2 = st2[0]
if tr2.stats.network != "OE":
    raise AssertionError("network mismatch: %s" % tr2.stats.network)
if tr2.stats.station != "TEST":
    raise AssertionError("station mismatch: %s" % tr2.stats.station)
if tr2.stats.channel != "BHZ":
    raise AssertionError("channel mismatch: %s" % tr2.stats.channel)
if tr2.stats.location != "":
    raise AssertionError("location mismatch: %s" % tr2.stats.location)
if abs(tr2.stats.sampling_rate - 20.0) > 1e-9:
    raise AssertionError("sampling_rate mismatch: %s" % tr2.stats.sampling_rate)
expected_start = UTCDateTime(2024, 1, 1, 0, 0, 0)
if abs(tr2.stats.starttime - expected_start) > 1e-6:
    raise AssertionError(
        "starttime mismatch: expected=%s actual=%s"
        % (expected_start, tr2.stats.starttime))
if tr2.stats.npts != 100:
    raise AssertionError("npts mismatch: %d" % tr2.stats.npts)
if not np.array_equal(tr2.data.astype(np.int32), data):
    raise AssertionError("roundtrip data mismatch")
print("ROUNDTRIP_OK:100")
' "${mseed_file}" 2>"${err_file}")"; then
        :
    else
        rc=$?
        printf 'FAIL: MiniSEED roundtrip command exited %s: %s\n' \
            "${rc}" "$(<"${err_file}")" >&2
        return 1
    fi

    if [[ "${output}" != "ROUNDTRIP_OK:100" ]]; then
        printf 'FAIL: MiniSEED roundtrip mismatch: expected=<ROUNDTRIP_OK:100> actual=<%s> stderr=<%s>\n' \
            "${output}" "$(<"${err_file}")" >&2
        return 1
    fi

    if [[ ! -s "${mseed_file}" ]]; then
        printf 'FAIL: MiniSEED output file missing or empty: %s\n' \
            "${mseed_file}" >&2
        return 1
    fi

    printf 'PASS: MiniSEED write/read roundtrip preserved trace metadata and samples\n'
}

test_example_stream_filter() {
    local output rc err_file

    err_file="${WORK_DIR}/filter.err"

    if output="$(python3 -c '
import numpy as np
from obspy import read
from obspy.signal.filter import highpass

st = read()
if len(st) != 3:
    raise AssertionError("expected 3 example traces, got %d" % len(st))
st = st.select(component="Z")
if len(st) != 1:
    raise AssertionError("expected 1 Z trace before filter, got %d" % len(st))
if st[0].stats.channel != "EHZ":
    raise AssertionError("unexpected channel: %s" % st[0].stats.channel)
before = np.array(st[0].data, copy=True)
st.filter(type="highpass", freq=3.0)
if len(st) != 1:
    raise AssertionError("expected 1 trace after filter, got %d" % len(st))
filtered = st[0].data
if np.array_equal(filtered, before):
    raise AssertionError("highpass filter did not change trace samples")
expected = highpass(before.astype(np.float64), freq=3.0,
                    df=st[0].stats.sampling_rate, corners=4,
                    zerophase=False)
if not np.allclose(filtered, expected, rtol=1e-6, atol=1e-6):
    max_diff = float(np.max(np.abs(filtered - expected)))
    raise AssertionError(
        "filtered samples differ from reference highpass, max_diff=%s"
        % max_diff)
print("FILTER_OK:%s" % st[0].stats.channel)
' 2>"${err_file}")"; then
        :
    else
        rc=$?
        printf 'FAIL: example stream filter command exited %s: %s\n' \
            "${rc}" "$(<"${err_file}")" >&2
        return 1
    fi

    if [[ "${output}" != "FILTER_OK:EHZ" ]]; then
        printf 'FAIL: example stream filter mismatch: expected=<FILTER_OK:EHZ> actual=<%s> stderr=<%s>\n' \
            "${output}" "$(<"${err_file}")" >&2
        return 1
    fi

    printf 'PASS: example stream read, highpass filter, and Z component selection\n'
}

main() {
    local failures=0

    WORK_DIR="$(mktemp -d)"

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_mseed_roundtrip; then
        failures=$((failures + 1))
    fi
    if ! test_example_stream_filter; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
