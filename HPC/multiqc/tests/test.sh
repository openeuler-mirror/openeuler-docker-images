#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"
BINARY="multiqc"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local out rc

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    if out="$("${BINARY}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: multiqc --version exited %s: %s\n' "${rc}" "${out}" >&2
        return 1
    fi

    if [[ "${out}" != "multiqc, version ${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<multiqc, version %s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${out}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${out}"
}

test_core_function() {
    local output rc analysis_dir out_dir check_output

    WORK_DIR="$(mktemp -d)"
    analysis_dir="${WORK_DIR}/input"
    out_dir="${WORK_DIR}/out"
    mkdir -p "${analysis_dir}" "${out_dir}"

    cat > "${analysis_dir}/sample1Log.final.out" <<'STARLOG'
                                 Started job on |	Dec 30 12:00:00
                             Started mapping on |	Dec 30 12:00:01
                                    Finished on |	Dec 30 12:00:02
       Mapping speed, Million of reads per hour |	1.00

                          Number of input reads |	1000
                      Average input read length |	100
                                    UNIQUE READS:
                   Uniquely mapped reads number |	800
                        Uniquely mapped reads % |	80.00%
                          Average mapped length |	99.50
                       Number of splices: Total |	100
            Number of splices: Annotated (sjdb) |	90
                       Number of splices: GT/AG |	88
                       Number of splices: GC/AG |	1
                       Number of splices: AT/AC |	0
               Number of splices: Non-canonical |	1
                      Mismatch rate per base, % |	0.50%
                         Deletion rate per base |	0.01%
                        Deletion average length |	1.50
                        Insertion rate per base |	0.01%
                       Insertion average length |	1.50
                             MULTI-MAPPING READS:
        Number of reads mapped to multiple loci |	100
             % of reads mapped to multiple loci |	10.00%
        Number of reads mapped to too many loci |	10
             % of reads mapped to too many loci |	1.00%
                                  UNMAPPED READS:
  % of reads unmapped: too many mismatches |	0.00%
            % of reads unmapped: too short |	8.00%
                % of reads unmapped: other |	1.00%
                                  CHIMERIC READS:
                       Number of chimeric reads |	0
                            % of chimeric reads |	0.00%
STARLOG

    if output="$("${BINARY}" --no-ansi --no-version-check --no-ai --force \
        --filename report --outdir "${out_dir}" "${analysis_dir}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: multiqc run exited %s\n%s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${out_dir}/report.html" ]]; then
        printf 'FAIL: expected non-empty HTML report at %s\n' \
            "${out_dir}/report.html" >&2
        printf 'multiqc output:\n%s\n' "${output}" >&2
        return 1
    fi

    if check_output="$(python3 - "${out_dir}" <<'PY' 2>&1
import json
import pathlib
import sys

out = pathlib.Path(sys.argv[1])
html_path = out / "report.html"
data_path = out / "report_data" / "multiqc_data.json"

html = html_path.read_text(encoding="utf-8", errors="replace")
if "STAR" not in html or "star_alignment_plot" not in html:
    raise SystemExit("HTML report does not contain STAR module plot data")

if not data_path.is_file():
    raise SystemExit(f"missing data JSON: {data_path}")

data = json.loads(data_path.read_text(encoding="utf-8"))
raw = data.get("report_saved_raw_data", {})
star = raw.get("multiqc_star")
if not isinstance(star, dict) or not star:
    raise SystemExit(f"missing multiqc_star raw data: keys={sorted(raw)}")

matched = False
for sample in star.values():
    if not isinstance(sample, dict):
        continue
    if (
        abs(float(sample.get("total_reads", -1)) - 1000.0) < 1e-6
        and abs(float(sample.get("uniquely_mapped", -1)) - 800.0) < 1e-6
        and abs(float(sample.get("multimapped", -1)) - 100.0) < 1e-6
        and abs(float(sample.get("mapped_percent", -1)) - 90.0) < 1e-6
    ):
        matched = True
        break
if not matched:
    raise SystemExit(f"parsed STAR metrics mismatch: {star}")
PY
)"; then
        :
    else
        printf 'FAIL: generated report validation failed: %s\n' "${check_output}" >&2
        return 1
    fi

    printf 'PASS: STAR log aggregation produced report HTML and exact parsed metrics\n'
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
