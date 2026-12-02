#!/bin/bash

# COPASI is a biochemical network simulation tool. This image installs the
# command-line engine CopasiSE (built with -DBUILD_GUI=OFF) into
# /opt/COPASI/bin and exposes it on PATH. CopasiSE --version prints the real
# version parsed from CopasiVersion.h, so the version is asserted exactly.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

COPASI_BIN="CopasiSE"

WORKDIR=""
cleanup() {
    [ -n "$WORKDIR" ] && [ -d "$WORKDIR" ] && rm -rf "$WORKDIR"
}
trap cleanup EXIT

# Write a minimal SBML model (first-order decay X -> P) and a SED-ML document
# that schedules a uniform time-course simulation and reports Time and the
# concentration of species X. This is the documented CopasiSE headless workflow:
# import the SED-ML document and run its scheduled tasks.
write_model_files() {
    WORKDIR="$(mktemp -d)"

    cat > "$WORKDIR/model.xml" <<'SBML_EOF'
<?xml version="1.0" encoding="UTF-8"?>
<sbml xmlns="http://www.sbml.org/sbml/level2/version4" level="2" version="4">
  <model id="model1" name="DecayModel">
    <listOfCompartments>
      <compartment id="compartment" name="compartment" size="1"/>
    </listOfCompartments>
    <listOfSpecies>
      <species id="X" name="X" compartment="compartment" initialAmount="10" constant="false"/>
      <species id="P" name="P" compartment="compartment" initialAmount="0" constant="false"/>
    </listOfSpecies>
    <listOfReactions>
      <reaction id="R1" name="R1" reversible="false">
        <listOfReactants>
          <speciesReference species="X" stoichiometry="1"/>
        </listOfReactants>
        <listOfProducts>
          <speciesReference species="P" stoichiometry="1"/>
        </listOfProducts>
        <kineticLaw>
          <math xmlns="http://www.w3.org/1998/Math/MathML">
            <apply>
              <times/>
              <ci> k1 </ci>
              <ci> X </ci>
            </apply>
          </math>
          <listOfParameters>
            <parameter id="k1" value="0.1"/>
          </listOfParameters>
        </kineticLaw>
      </reaction>
    </listOfReactions>
  </model>
</sbml>
SBML_EOF

    cat > "$WORKDIR/model.sedml" <<'SEDML_EOF'
<?xml version="1.0" encoding="UTF-8"?>
<sedML xmlns="http://sed-ml.org/" level="1" version="1">
  <listOfSimulations>
    <uniformTimeCourse id="sim1" initialTime="0" outputStartTime="0" outputEndTime="10" numberOfPoints="20">
      <algorithm kisaoID="KISAO:0000019"/>
    </uniformTimeCourse>
  </listOfSimulations>
  <listOfModels>
    <model id="model1" language="urn:sedml:language:sbml" source="model.xml"/>
  </listOfModels>
  <listOfTasks>
    <task id="task1" modelReference="model1" simulationReference="sim1"/>
  </listOfTasks>
  <listOfDataGenerators>
    <dataGenerator id="time" name="Time">
      <listOfVariables>
        <variable id="var_time" symbol="urn:sedml:symbol:time" taskReference="task1"/>
      </listOfVariables>
      <math xmlns="http://www.w3.org/1998/Math/MathML">
        <ci> var_time </ci>
      </math>
    </dataGenerator>
    <dataGenerator id="X_1" name="X">
      <listOfVariables>
        <variable id="p1_X" name="X" target="/sbml:sbml/sbml:model/sbml:listOfSpecies/sbml:species[@id=&apos;X&apos;]" taskReference="task1"/>
      </listOfVariables>
      <math xmlns="http://www.w3.org/1998/Math/MathML">
        <ci> p1_X </ci>
      </math>
    </dataGenerator>
  </listOfDataGenerators>
  <listOfOutputs>
    <report id="report1" name="TimeCourse">
      <listOfDataSets>
        <dataSet id="ds_time" label="Time" dataReference="time"/>
        <dataSet id="ds_X" label="X" dataReference="X_1"/>
      </listOfDataSets>
    </report>
  </listOfOutputs>
</sedML>
SEDML_EOF
}

test_version() {
    local out ver_line ver

    if ! command -v "$COPASI_BIN" >/dev/null 2>&1; then
        echo "FAIL: $COPASI_BIN not found on PATH"
        return 1
    fi

    out="$("$COPASI_BIN" --version 2>&1 || true)"
    ver_line="$(printf '%s\n' "$out" | grep -m1 '^COPASI ')"
    ver="$(printf '%s\n' "$ver_line" | sed -n 's/^COPASI \([0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*\).*/\1/p')"

    if [ -n "$ver" ] && [ "$ver" = "$EXPECTED_VERSION" ]; then
        echo "PASS: exact version $ver"
        return 0
    fi

    echo "FAIL: expected version $EXPECTED_VERSION, got '${ver:-$ver_line}'"
    return 1
}

test_sedml_simulation() {
    local rc report

    write_model_files
    report="$WORKDIR/result.txt"

    ( cd "$WORKDIR" && "$COPASI_BIN" --importSEDML "$WORKDIR/model.sedml" --report-file "$report" --maxTime 60 ) >"$WORKDIR/run.log" 2>&1
    rc=$?

    if [ "$rc" -ne 0 ]; then
        echo "FAIL: CopasiSE --importSEDML exited $rc"
        return 1
    fi

    if [ ! -s "$report" ]; then
        echo "FAIL: SED-ML time-course produced no report file"
        return 1
    fi

    if ! grep -q 'X' "$report"; then
        echo "FAIL: report does not contain species X column"
        return 1
    fi

    echo "PASS: SED-ML time-course simulation wrote report with species X"
    return 0
}

main() {
    local failures=0

    test_version || failures=$((failures + 1))
    test_sedml_simulation || failures=$((failures + 1))

    if [ "$failures" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi

    echo "TESTS_FAILED: $failures failure(s)"
    return 1
}

main "$@"
