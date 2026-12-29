#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="emu"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

create_inputs() {
    python3 - "${WORK_DIR}" <<'PY'
import os
import sys

root = sys.argv[1]
bases = "ACGT"


def make_sequence(seed, length=1000):
    x = seed
    out = []
    for _ in range(length):
        x = (1103515245 * x + 12345) & 0x7FFFFFFF
        out.append(bases[(x >> 16) & 3])
    return "".join(out)


unique_sub = make_sequence(12345)
unique_cer = make_sequence(22222)
unique_ecol = make_sequence(67890)
shared_region = make_sequence(11111)

seq_sub = unique_sub + shared_region
seq_cer = unique_cer
seq_ecol = unique_ecol + shared_region

with open(os.path.join(root, "db.fasta"), "w", encoding="utf-8") as fh:
    fh.write(">seqSub\n" + seq_sub + "\n")
    fh.write(">seqCer\n" + seq_cer + "\n")
    fh.write(">seqEcol\n" + seq_ecol + "\n")

with open(os.path.join(root, "seq2tax.map"), "w", encoding="utf-8") as fh:
    fh.write("seqSub\t1423\n")
    fh.write("seqCer\t1424\n")
    fh.write("seqEcol\t562\n")

with open(os.path.join(root, "taxonomy.tsv"), "w", encoding="utf-8") as fh:
    fh.write("tax_id\tspecies\tgenus\tfamily\torder\tclass\tphylum\tsuperkingdom\n")
    fh.write(
        "1423\tBacillus subtilis\tBacillus\tBacillaceae\tBacillales\t"
        "Bacilli\tFirmicutes\tBacteria\n"
    )
    fh.write(
        "1424\tBacillus cereus\tBacillus\tBacillaceae\tBacillales\t"
        "Bacilli\tFirmicutes\tBacteria\n"
    )
    fh.write(
        "562\tEscherichia coli\tEscherichia\tEnterobacteriaceae\t"
        "Enterobacterales\tGammaproteobacteria\tProteobacteria\tBacteria\n"
    )

with open(os.path.join(root, "reads.fasta"), "w", encoding="utf-8") as fh:
    for idx in range(1, 5):
        fh.write(f">readSub{idx}\n{unique_sub}\n")
    for idx in range(1, 3):
        fh.write(f">readCer{idx}\n{unique_cer}\n")
    fh.write(f">readEcol1\n{unique_ecol}\n")
    fh.write(f">readShared1\n{shared_region}\n")

with open(os.path.join(root, "reads2.fasta"), "w", encoding="utf-8") as fh:
    for idx in range(1, 3):
        fh.write(f">readSub2{idx}\n{unique_sub}\n")
    for idx in range(1, 3):
        fh.write(f">readCer2{idx}\n{unique_cer}\n")
    for idx in range(1, 4):
        fh.write(f">readEcol2{idx}\n{unique_ecol}\n")
    fh.write(f">readShared2\n{shared_region}\n")
PY
}

test_version() {
    local output rc

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    if output="$("${BINARY}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: --version exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [ "${output}" != "emu v${EXPECTED_VERSION}" ]; then
        printf 'FAIL: version mismatch: expected=<emu v%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${output}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${output}"
}

test_build_database() {
    local output rc db_dir

    db_dir="${WORK_DIR}/testdb"
    if output="$(cd "${WORK_DIR}" && "${BINARY}" build-database testdb \
        --sequences "${WORK_DIR}/db.fasta" \
        --seq2tax "${WORK_DIR}/seq2tax.map" \
        --taxonomy-list "${WORK_DIR}/taxonomy.tsv" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: build-database exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${db_dir}/species_taxid.fasta" || ! -s "${db_dir}/taxonomy.tsv" ]]; then
        printf 'FAIL: build-database did not create database files in %s: %s\n' \
            "${db_dir}" "${output}" >&2
        return 1
    fi

    if ! grep -q '^>1423:testdb:' "${db_dir}/species_taxid.fasta" || \
       ! grep -q '^>1424:testdb:' "${db_dir}/species_taxid.fasta" || \
       ! grep -q '^>562:testdb:' "${db_dir}/species_taxid.fasta"; then
        printf 'FAIL: database fasta missing expected species taxid headers\n' >&2
        return 1
    fi

    if ! grep -q 'Bacillus subtilis' "${db_dir}/taxonomy.tsv" || \
       ! grep -q 'Bacillus cereus' "${db_dir}/taxonomy.tsv" || \
       ! grep -q 'Escherichia coli' "${db_dir}/taxonomy.tsv"; then
        printf 'FAIL: database taxonomy.tsv missing expected species rows\n' >&2
        return 1
    fi

    printf 'PASS: build-database creates taxonomy.tsv and species_taxid.fasta\n'
}

test_abundance() {
    local output rc tsv report

    if output="$(cd "${WORK_DIR}" && "${BINARY}" abundance "${WORK_DIR}/reads.fasta" \
        --db "${WORK_DIR}/testdb" \
        --output-dir "${WORK_DIR}/results" \
        --threads 1 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: abundance exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if ! printf '%s\n' "${output}" | grep -q 'Mapped read count: 8'; then
        printf 'FAIL: abundance did not map all 8 reads (including ambiguous read): %s\n' \
            "${output}" >&2
        return 1
    fi

    tsv="${WORK_DIR}/results/reads_rel-abundance.tsv"
    if [[ ! -s "${tsv}" ]]; then
        printf 'FAIL: abundance output missing: %s (command output: %s)\n' \
            "${tsv}" "${output}" >&2
        return 1
    fi

    if report="$(python3 - "${tsv}" <<'PY'
import csv
import sys

with open(sys.argv[1], "r", encoding="utf-8") as fh:
    rows = list(csv.DictReader(fh, delimiter="\t"))

abundance = {}
for row in rows:
    species = (row.get("species") or "").strip()
    if species and species != "nan":
        abundance[species] = float(row["abundance"])

expected = {
    "Bacillus subtilis": 0.60,
    "Bacillus cereus": 0.25,
    "Escherichia coli": 0.15,
}
for species, value in expected.items():
    actual = abundance.get(species)
    if actual is None:
        print("missing species %s in %r" % (species, abundance))
        sys.exit(1)
    if abs(actual - value) > 0.01:
        print("species %s expected %.4f got %.4f" % (species, value, actual))
        sys.exit(1)

print("abundances=%r" % abundance)
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: abundance result mismatch (rc=%s): %s\n' "${rc}" "${report}" >&2
        return 1
    fi

    printf 'PASS: abundance estimates 4:2:1 species mixture with ambiguous read: %s\n' "${report}"
}

test_collapse_taxonomy() {
    local output rc input collapsed report

    input="${WORK_DIR}/results/reads_rel-abundance.tsv"
    collapsed="${WORK_DIR}/results/reads_rel-abundance-genus.tsv"
    if output="$("${BINARY}" collapse-taxonomy "${input}" genus 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: collapse-taxonomy exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${collapsed}" ]]; then
        printf 'FAIL: collapsed taxonomy output missing: %s\n' "${collapsed}" >&2
        return 1
    fi

    if report="$(python3 - "${collapsed}" <<'PY'
import csv
import sys

with open(sys.argv[1], "r", encoding="utf-8") as fh:
    rows = list(csv.DictReader(fh, delimiter="\t"))

values = {}
duplicates = set()
for row in rows:
    genus = (row.get("genus") or "").strip()
    if genus and genus != "nan":
        if genus in values:
            duplicates.add(genus)
        values[genus] = float(row["abundance"])

if duplicates:
    print("duplicate genus rows after collapse: %r" % (sorted(duplicates),))
    sys.exit(1)

expected = {"Bacillus": 0.85, "Escherichia": 0.15}
for genus, value in expected.items():
    actual = values.get(genus)
    if actual is None:
        print("missing genus %s in %r" % (genus, values))
        sys.exit(1)
    if abs(actual - value) > 0.01:
        print("genus %s expected %.4f got %.4f" % (genus, value, actual))
        sys.exit(1)

print("genera=%r" % values)
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: collapsed taxonomy mismatch (rc=%s): %s\n' "${rc}" "${report}" >&2
        return 1
    fi

    printf 'PASS: collapse-taxonomy sums multiple species into genus: %s\n' "${report}"
}

test_combine_outputs() {
    local output rc combine_dir tsv tsv2 combined report

    if output="$(cd "${WORK_DIR}" && "${BINARY}" abundance "${WORK_DIR}/reads2.fasta" \
        --db "${WORK_DIR}/testdb" \
        --output-dir "${WORK_DIR}/results2" \
        --threads 1 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: second abundance run exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    combine_dir="${WORK_DIR}/combine_inputs"
    tsv="${WORK_DIR}/results/reads_rel-abundance.tsv"
    tsv2="${WORK_DIR}/results2/reads2_rel-abundance.tsv"
    combined="${combine_dir}/emu-combined-genus.tsv"
    mkdir -p "${combine_dir}"
    cp "${tsv}" "${combine_dir}/sample1_rel-abundance.tsv"
    cp "${tsv2}" "${combine_dir}/sample2_rel-abundance.tsv"

    if output="$("${BINARY}" combine-outputs "${combine_dir}" genus 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: combine-outputs exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${combined}" ]]; then
        printf 'FAIL: combined output missing: %s\n' "${combined}" >&2
        return 1
    fi

    if report="$(python3 - "${combined}" <<'PY'
import csv
import sys

with open(sys.argv[1], "r", encoding="utf-8") as fh:
    reader = csv.DictReader(fh, delimiter="\t")
    fieldnames = reader.fieldnames or []
    rows = list(reader)

for column in ("genus", "sample1", "sample2"):
    if column not in fieldnames:
        print("missing expected column %s in %r" % (column, fieldnames))
        sys.exit(1)

values = {}
for row in rows:
    genus = (row.get("genus") or "").strip()
    if genus and genus != "nan":
        values[genus] = (float(row["sample1"]), float(row["sample2"]))

expected = {
    "Bacillus": (0.85, 0.55),
    "Escherichia": (0.15, 0.45),
}
for genus, (value1, value2) in expected.items():
    actual = values.get(genus)
    if actual is None:
        print("missing genus %s in %r" % (genus, values))
        sys.exit(1)
    if abs(actual[0] - value1) > 0.01 or abs(actual[1] - value2) > 0.01:
        print("genus %s expected (%.4f, %.4f) got (%s)"
              % (genus, value1, value2, actual))
        sys.exit(1)

print("combined=%r" % values)
PY
)"; then
        :
    else
        rc=$?
        printf 'FAIL: combined output mismatch (rc=%s): %s\n' "${rc}" "${report}" >&2
        return 1
    fi

    printf 'PASS: combine-outputs merges two sample genus tables: %s\n' "${report}"
}

main() {
    local failures=0

    WORK_DIR="$(mktemp -d)"
    if ! create_inputs; then
        printf 'FAIL: failed to create synthetic test inputs\n' >&2
        return 1
    fi

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_build_database; then
        failures=$((failures + 1))
    fi
    if ! test_abundance; then
        failures=$((failures + 1))
    fi
    if ! test_collapse_taxonomy; then
        failures=$((failures + 1))
    fi
    if ! test_combine_outputs; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
