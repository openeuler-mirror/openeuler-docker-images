#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

RMATS_PY="/rmats/rmats.py"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc

    if ! command -v python3 >/dev/null 2>&1; then
        printf 'FAIL: python3 not found in runtime image\n' >&2
        return 1
    fi

    if output="$(python3 "${RMATS_PY}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: rmats --version exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != "${EXPECTED_VERSION}" && "${output}" != "v${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact rmats version: %s\n' "${output}"
    return 0
}

test_core_pipeline() {
    local output rc

    if ! command -v python3 >/dev/null 2>&1; then
        printf 'FAIL: python3 not found in runtime image\n' >&2
        return 1
    fi

    WORK_DIR="$(mktemp -d)" || {
        printf 'FAIL: could not create temporary directory\n' >&2
        return 1
    }

    if ! python3 - "${WORK_DIR}" <<'PY'
import os
import struct
import sys
import zlib

work_dir = sys.argv[1]


def reg2bin(beg, end):
    end -= 1
    if beg >> 14 == end >> 14:
        return ((1 << 15) - 1) // 7 + (beg >> 14)
    if beg >> 17 == end >> 17:
        return ((1 << 12) - 1) // 7 + (beg >> 17)
    if beg >> 20 == end >> 20:
        return ((1 << 9) - 1) // 7 + (beg >> 20)
    if beg >> 23 == end >> 23:
        return ((1 << 6) - 1) // 7 + (beg >> 23)
    if beg >> 26 == end >> 26:
        return ((1 << 3) - 1) // 7 + (beg >> 26)
    return 0


CIGAR_OPS = {'M': 0, 'I': 1, 'D': 2, 'N': 3, 'S': 4,
             'H': 5, 'P': 6, '=': 7, 'X': 8}


def parse_cigar(cigar):
    ops = []
    num = ''
    for ch in cigar:
        if ch.isdigit():
            num += ch
        else:
            ops.append((int(num), CIGAR_OPS[ch]))
            num = ''
    return ops


def bgzf_block(data):
    compressor = zlib.compressobj(6, zlib.DEFLATED, -15)
    cdata = compressor.compress(data) + compressor.flush()
    total = 18 + len(cdata) + 8
    bsize = total - 1
    header = struct.pack('<BBBBIBBH', 31, 139, 8, 4, 0, 0, 255, 6)
    extra = b'BC' + struct.pack('<HH', 2, bsize)
    footer = struct.pack('<II', zlib.crc32(data) & 0xffffffff,
                         len(data) & 0xffffffff)
    return header + extra + cdata + footer


def encode_record(name, flag, ref_id, pos_1based, mapq, cigar,
                  next_ref_id, next_pos_1based, tlen, nh=1):
    pos = pos_1based - 1
    next_pos = next_pos_1based - 1 if next_pos_1based > 0 else -1
    name_bytes = name.encode('ascii') + b'\x00'
    ops = parse_cigar(cigar)
    cigar_bytes = b''.join(
        struct.pack('<I', (length << 4) | op) for length, op in ops)
    aligned_len = sum(length for length, op in ops
                      if op in (0, 2, 3, 7, 8))
    bin_value = reg2bin(pos, pos + aligned_len)
    core = struct.pack(
        '<iiBBHHHiiii', ref_id, pos, len(name_bytes), mapq, bin_value,
        len(ops), flag, 0, next_ref_id, next_pos, tlen)
    aux = b'NH' + b'i' + struct.pack('<i', nh)
    body = core + name_bytes + cigar_bytes + aux
    return struct.pack('<i', len(body)) + body


def write_bam(path, records):
    header_text = '@HD\tVN:1.4\tSO:coordinate\n@SQ\tSN:1\tLN:1000\n'
    data = bytearray()
    data += b'BAM\x01'
    text = header_text.encode('ascii')
    data += struct.pack('<i', len(text))
    data += text
    data += struct.pack('<i', 1)
    ref_name = b'1\x00'
    data += struct.pack('<i', len(ref_name))
    data += ref_name
    data += struct.pack('<i', 1000)
    for rec in sorted(records, key=lambda r: r['pos_1based']):
        data += encode_record(**rec)
    with open(path, 'wb') as fh:
        fh.write(bgzf_block(bytes(data)))
        fh.write(bgzf_block(b''))


def pair_records(template, pos1, cigar1, pos2, cigar2):
    return [
        dict(name=template, flag=99, ref_id=0, pos_1based=pos1, mapq=0,
             cigar=cigar1, next_ref_id=0, next_pos_1based=pos2, tlen=400),
        dict(name=template, flag=147, ref_id=0, pos_1based=pos2, mapq=0,
             cigar=cigar2, next_ref_id=0, next_pos_1based=pos1, tlen=-400),
    ]


with open(os.path.join(work_dir, 'test.gtf'), 'w') as fh:
    for feature, start, end, attrs in [
        ('gene', 1, 500, 'gene_id "G1"; gene_name "G1";'),
        ('transcript', 1, 500,
         'gene_id "G1"; transcript_id "T1"; gene_name "G1";'),
        ('exon', 1, 100,
         'gene_id "G1"; transcript_id "T1"; gene_name "G1";'),
        ('exon', 201, 300,
         'gene_id "G1"; transcript_id "T1"; gene_name "G1";'),
        ('exon', 401, 500,
         'gene_id "G1"; transcript_id "T1"; gene_name "G1";'),
    ]:
        fh.write('\t'.join(['1', 'processed_transcript', feature,
                            str(start), str(end), '.', '+', '.', attrs]) + '\n')

sample_1 = [
    os.path.join(work_dir, 'sample_1_rep_1.bam'),
    os.path.join(work_dir, 'sample_1_rep_2.bam'),
]
sample_2 = [
    os.path.join(work_dir, 'sample_2_rep_1.bam'),
    os.path.join(work_dir, 'sample_2_rep_2.bam'),
]

write_bam(sample_1[0], pair_records('s1r1', 76, '25M100N25M', 426, '50M'))
write_bam(sample_1[1], pair_records('s1r2', 26, '50M', 276, '25M100N25M'))
write_bam(sample_2[0], pair_records('s2r1', 76, '25M300N25M', 426, '50M'))
write_bam(sample_2[1], pair_records('s2r2', 26, '50M', 76, '25M300N25M'))

with open(os.path.join(work_dir, 'b1.txt'), 'w') as fh:
    fh.write(','.join(sample_1))
with open(os.path.join(work_dir, 'b2.txt'), 'w') as fh:
    fh.write(','.join(sample_2))
PY
    then
        printf 'FAIL: could not generate synthetic GTF/BAM inputs\n' >&2
        return 1
    fi

    if output="$(python3 "${RMATS_PY}" \
        --b1 "${WORK_DIR}/b1.txt" \
        --b2 "${WORK_DIR}/b2.txt" \
        --gtf "${WORK_DIR}/test.gtf" \
        -t paired \
        --readLength 50 \
        --nthread 1 \
        --od "${WORK_DIR}/out" \
        --tmp "${WORK_DIR}/tmp" \
        --task both 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: rmats pipeline exited %s:\n%s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if ! python3 - "${WORK_DIR}" <<'PY'
import os
import sys

work_dir = sys.argv[1]
out_dir = os.path.join(work_dir, 'out')
tmp_dir = os.path.join(work_dir, 'tmp')


def fail(message):
    print(message, file=sys.stderr)
    sys.exit(1)


def read_table(path):
    with open(path, 'r') as fh:
        lines = [line.rstrip('\n').split('\t') for line in fh if line.strip()]
    if not lines:
        fail('empty table: {}'.format(path))
    return lines[0], lines[1:]


for name in ['SE.MATS.JC.txt', 'SE.MATS.JCEC.txt', 'fromGTF.SE.txt',
             'JC.raw.input.SE.txt', 'summary.txt']:
    path = os.path.join(out_dir, name)
    if not os.path.isfile(path):
        fail('missing expected output file: {}'.format(path))

rmats_files = [f for f in os.listdir(tmp_dir) if f.endswith('.rmats')]
if len(rmats_files) != 4:
    fail('expected 4 prep .rmats files, found {}'.format(len(rmats_files)))

header, rows = read_table(os.path.join(out_dir, 'fromGTF.SE.txt'))
if len(rows) != 1:
    fail('expected 1 fromGTF.SE row, found {}'.format(len(rows)))
row = dict(zip(header, rows[0]))
if row.get('exonStart_0base') != '200' or row.get('exonEnd') != '300':
    fail('unexpected SE event coordinates: {}'.format(row))

header, rows = read_table(os.path.join(out_dir, 'JC.raw.input.SE.txt'))
if len(rows) != 1:
    fail('expected 1 JC.raw.input.SE row, found {}'.format(len(rows)))
row = dict(zip(header, rows[0]))
expected_counts = {
    'IJC_SAMPLE_1': '1,1',
    'SJC_SAMPLE_1': '0,0',
    'IJC_SAMPLE_2': '0,0',
    'SJC_SAMPLE_2': '1,1',
}
for key, value in expected_counts.items():
    if row.get(key) != value:
        fail('unexpected {}: expected=<{}> actual=<{}>'.format(
            key, value, row.get(key)))

header, rows = read_table(os.path.join(out_dir, 'SE.MATS.JC.txt'))
if len(rows) != 1:
    fail('expected 1 SE.MATS.JC row, found {}'.format(len(rows)))
row = dict(zip(header, rows[0]))
for key in ['PValue', 'FDR']:
    value = row.get(key)
    try:
        number = float(value)
    except (TypeError, ValueError):
        fail('non-numeric {}: {}'.format(key, value))
    if not (0.0 <= number <= 1.0):
        fail('{} out of [0,1]: {}'.format(key, value))

inc1 = row.get('IncLevel1', '').split(',')
inc2 = row.get('IncLevel2', '').split(',')
if len(inc1) != 2 or len(inc2) != 2:
    fail('unexpected IncLevel column lengths: {} / {}'.format(inc1, inc2))
if abs(float(inc1[0]) - 1.0) > 1e-6 or abs(float(inc1[1]) - 1.0) > 1e-6:
    fail('unexpected IncLevel1: {}'.format(row.get('IncLevel1')))
if abs(float(inc2[0]) - 0.0) > 1e-6 or abs(float(inc2[1]) - 0.0) > 1e-6:
    fail('unexpected IncLevel2: {}'.format(row.get('IncLevel2')))
if abs(float(row.get('IncLevelDifference')) - 1.0) > 1e-6:
    fail('unexpected IncLevelDifference: {}'.format(
        row.get('IncLevelDifference')))
PY
    then
        printf 'FAIL: rmats output validation failed\n' >&2
        return 1
    fi

    printf 'PASS: rmats prep+post pipeline produced expected SE splicing counts\n'
    return 0
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_core_pipeline; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
    return 0
}

main "$@"
