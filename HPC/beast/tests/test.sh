#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BEAST_BIN="beast"
WORK_DIR=""
BEAST_PID=""

cleanup() {
    if [[ -n "${BEAST_PID}" ]]; then
        kill "${BEAST_PID}" 2>/dev/null
        wait "${BEAST_PID}" 2>/dev/null
    fi
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

extract_version() {
    local output="$1"
    local line

    while IFS= read -r line; do
        if [[ "${line}" =~ BEAST\ v([^,[:space:]]+), ]]; then
            printf '%s\n' "${BASH_REMATCH[1]}"
            return 0
        fi
    done <<<"${output}"
    return 1
}

test_version() {
    local output rc reported

    if ! command -v "${BEAST_BIN}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BEAST_BIN}" >&2
        return 1
    fi

    if output="$("${BEAST_BIN}" -version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: beast -version exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if ! reported="$(extract_version "${output}")"; then
        printf 'FAIL: could not find BEAST version in output: %s\n' "${output}" >&2
        return 1
    fi

    if [[ "${reported}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${reported}" >&2
        return 1
    fi

    printf 'PASS: exact BEAST version %s\n' "${reported}"
}

test_mcmc_analysis() {
    local rc elapsed log_file tree_file

    WORK_DIR="$(mktemp -d)"
    log_file="${WORK_DIR}/beast_test.log"
    tree_file="${WORK_DIR}/beast_test.trees"

    cat > "${WORK_DIR}/analysis.xml" <<'EOF'
<?xml version="1.0" standalone="yes"?>
<beast>
  <taxa id="taxa">
    <taxon id="A"/>
    <taxon id="B"/>
    <taxon id="C"/>
    <taxon id="D"/>
  </taxa>
  <alignment id="alignment" dataType="nucleotide">
    <sequence><taxon idref="A"/>AACAAACGTACG</sequence>
    <sequence><taxon idref="B"/>AACCAGCGTAAG</sequence>
    <sequence><taxon idref="C"/>AACTCCCGTCGG</sequence>
    <sequence><taxon idref="D"/>AACACCCGTCGA</sequence>
  </alignment>
  <patterns id="patterns" from="1" strip="false">
    <alignment idref="alignment"/>
  </patterns>
  <constantSize id="constant" units="years">
    <populationSize>
      <parameter id="constant.popSize" value="1.0" lower="0.0"/>
    </populationSize>
  </constantSize>
  <coalescentSimulator id="startingTree">
    <taxa idref="taxa"/>
    <constantSize idref="constant"/>
  </coalescentSimulator>
  <treeModel id="treeModel">
    <coalescentTree idref="startingTree"/>
    <rootHeight>
      <parameter id="treeModel.rootHeight"/>
    </rootHeight>
    <nodeHeights internalNodes="true">
      <parameter id="treeModel.internalNodeHeights"/>
    </nodeHeights>
    <nodeHeights internalNodes="true" rootNode="true">
      <parameter id="treeModel.allInternalNodeHeights"/>
    </nodeHeights>
  </treeModel>
  <treeHeightStatistic id="rootHeight">
    <treeModel idref="treeModel"/>
  </treeHeightStatistic>
  <treeLengthStatistic id="treeLength">
    <treeModel idref="treeModel"/>
  </treeLengthStatistic>
  <coalescentLikelihood id="coalescent">
    <model>
      <constantSize idref="constant"/>
    </model>
    <intervals>
      <treeIntervals>
        <treeModel idref="treeModel"/>
      </treeIntervals>
    </intervals>
  </coalescentLikelihood>
  <strictClockBranchRates id="branchRates">
    <rate>
      <parameter id="clock.rate" value="1.0"/>
    </rate>
  </strictClockBranchRates>
  <HKYModel id="jc">
    <frequencies>
      <frequencyModel dataType="nucleotide">
        <frequencies>
          <parameter id="frequencies" value="0.25 0.25 0.25 0.25"/>
        </frequencies>
      </frequencyModel>
    </frequencies>
    <kappa>
      <parameter value="1.0"/>
    </kappa>
  </HKYModel>
  <siteModel id="siteModel">
    <substitutionModel>
      <HKYModel idref="jc"/>
    </substitutionModel>
  </siteModel>
  <treeDataLikelihood id="treeLikelihood" useAmbiguities="false" usePreOrder="false">
    <partition>
      <patterns idref="patterns"/>
      <siteModel idref="siteModel"/>
    </partition>
    <treeModel idref="treeModel"/>
    <strictClockBranchRates idref="branchRates"/>
  </treeDataLikelihood>
  <operators id="operators" optimizationSchedule="log">
    <deltaExchange delta="0.01" weight="1">
      <parameter idref="frequencies"/>
    </deltaExchange>
    <subtreeLeap size="1.0" weight="30">
      <treeModel idref="treeModel"/>
    </subtreeLeap>
    <fixedHeightSubtreePruneRegraft weight="3">
      <treeModel idref="treeModel"/>
    </fixedHeightSubtreePruneRegraft>
    <scaleOperator scaleFactor="0.75" weight="3">
      <parameter idref="constant.popSize"/>
    </scaleOperator>
  </operators>
  <mcmc id="mcmc" chainLength="10000000" autoOptimize="true">
    <joint id="joint">
      <prior id="prior">
        <dirichletPrior alpha="1.0" sumsTo="1.0">
          <parameter idref="frequencies"/>
        </dirichletPrior>
        <gammaPrior shape="0.001" scale="1000.0" offset="0.0">
          <parameter idref="constant.popSize"/>
        </gammaPrior>
        <coalescentLikelihood idref="coalescent"/>
        <strictClockBranchRates idref="branchRates"/>
      </prior>
      <likelihood id="likelihood">
        <treeDataLikelihood idref="treeLikelihood"/>
      </likelihood>
    </joint>
    <operators idref="operators"/>
    <log id="fileLog" logEvery="1000" fileName="beast_test.log" overwrite="true">
      <joint idref="joint"/>
      <prior idref="prior"/>
      <likelihood idref="likelihood"/>
      <treeHeightStatistic idref="rootHeight"/>
      <parameter idref="constant.popSize"/>
      <parameter idref="frequencies"/>
      <parameter idref="clock.rate"/>
    </log>
    <logTree id="treeFileLog" logEvery="1000" nexusFormat="true" fileName="beast_test.trees" sortTranslationTable="true">
      <treeModel idref="treeModel"/>
    </logTree>
  </mcmc>
</beast>
EOF

    (
        cd "${WORK_DIR}" &&
        exec "${BEAST_BIN}" -java -overwrite -chain_length 20 -log_every 5 \
            "${WORK_DIR}/analysis.xml"
    ) >"${WORK_DIR}/beast.stdout" 2>"${WORK_DIR}/beast.stderr" &
    BEAST_PID=$!

    elapsed=0
    while kill -0 "${BEAST_PID}" 2>/dev/null; do
        if (( elapsed >= 180 )); then
            printf 'FAIL: BEAST analysis did not finish within 180s\n' >&2
            kill "${BEAST_PID}" 2>/dev/null
            wait "${BEAST_PID}" 2>/dev/null
            BEAST_PID=""
            return 1
        fi
        sleep 1
        elapsed=$((elapsed + 1))
    done

    if wait "${BEAST_PID}"; then
        rc=0
    else
        rc=$?
    fi
    BEAST_PID=""

    if [[ "${rc}" -ne 0 ]]; then
        printf 'FAIL: BEAST analysis exited %s\n' "${rc}" >&2
        if [[ -s "${WORK_DIR}/beast.stderr" ]]; then
            tail -n 30 "${WORK_DIR}/beast.stderr" >&2
        fi
        if [[ -s "${WORK_DIR}/beast.stdout" ]]; then
            tail -n 30 "${WORK_DIR}/beast.stdout" >&2
        fi
        return 1
    fi

    if [[ ! -s "${log_file}" ]]; then
        printf 'FAIL: expected BEAST trace log missing or empty: %s\n' "${log_file}" >&2
        return 1
    fi
    if [[ ! -s "${tree_file}" ]]; then
        printf 'FAIL: expected BEAST tree log missing or empty: %s\n' "${tree_file}" >&2
        return 1
    fi

    if ! grep -q 'constant.popSize' "${log_file}"; then
        printf 'FAIL: trace log lacks constant.popSize column header\n' >&2
        tail -n 10 "${log_file}" >&2
        return 1
    fi
    if ! grep -q 'clock.rate' "${log_file}"; then
        printf 'FAIL: trace log lacks clock.rate column header\n' >&2
        tail -n 10 "${log_file}" >&2
        return 1
    fi
    if [[ "$(grep -c '^[[:space:]]*[0-9]' "${log_file}")" -lt 2 ]]; then
        printf 'FAIL: trace log contains fewer than two sampled states\n' >&2
        tail -n 10 "${log_file}" >&2
        return 1
    fi
    if ! grep -q '#NEXUS' "${tree_file}"; then
        printf 'FAIL: tree log is not a NEXUS file\n' >&2
        return 1
    fi

    printf 'PASS: BEAST parsed XML, ran MCMC, and wrote trace and tree logs\n'
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_mcmc_analysis; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
