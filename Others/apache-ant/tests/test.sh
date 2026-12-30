#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

ANT_BIN="ant"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc first_line reported

    if ! command -v "${ANT_BIN}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${ANT_BIN}" >&2
        return 1
    fi

    if output="$("${ANT_BIN}" -version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: "%s -version" exited %s: %s\n' \
            "${ANT_BIN}" "${rc}" "${output}" >&2
        return 1
    fi

    first_line="${output%%$'\n'*}"
    if [[ "${first_line}" =~ ^Apache\ Ant\(TM\)\ version\ ([0-9]+\.[0-9]+\.[0-9]+)\ compiled\ on ]]; then
        reported="${BASH_REMATCH[1]}"
    else
        printf 'FAIL: unexpected ant version output: <%s>\n' "${first_line}" >&2
        return 1
    fi

    if [[ "${reported}" != "${EXPECTED_VERSION}" ]]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${reported}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${reported}"
}

test_build_java_project() {
    local project="${WORK_DIR}/project"
    local output rc probe_file expected="ant-probe-ok"

    if ! command -v "${ANT_BIN}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${ANT_BIN}" >&2
        return 1
    fi

    mkdir -p "${project}/src"

    cat > "${project}/src/Probe.java" <<'JAVA'
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Paths;

public class Probe {
    public static void main(String[] args) throws Exception {
        Files.write(Paths.get(args[1]), args[0].getBytes(StandardCharsets.UTF_8));
        System.out.println("PROBE:" + args[0]);
    }
}
JAVA

    cat > "${project}/build.xml" <<'XML'
<project name="ant-probe" default="run">
  <property name="build.dir" location="build"/>
  <property name="out.file" location="probe-output.txt"/>
  <target name="compile">
    <mkdir dir="${build.dir}"/>
    <javac srcdir="src" destdir="${build.dir}" includeantruntime="false"/>
  </target>
  <target name="run" depends="compile">
    <java classname="Probe" classpath="${build.dir}" fork="true">
      <arg value="ant-probe-ok"/>
      <arg value="${out.file}"/>
    </java>
  </target>
</project>
XML

    if output="$(cd "${project}" && "${ANT_BIN}" -noinput -f build.xml 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: ant build exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != *"BUILD SUCCESSFUL"* ]]; then
        printf 'FAIL: ant build did not report BUILD SUCCESSFUL: %s\n' \
            "${output}" >&2
        return 1
    fi

    if [[ "${output}" != *"PROBE:ant-probe-ok"* ]]; then
        printf 'FAIL: compiled Java program did not emit expected output: %s\n' \
            "${output}" >&2
        return 1
    fi

    if [[ ! -f "${project}/build/Probe.class" ]]; then
        printf 'FAIL: ant javac task did not compile Probe.class\n' >&2
        return 1
    fi

    probe_file="${project}/probe-output.txt"
    if [[ ! -f "${probe_file}" ]]; then
        printf 'FAIL: compiled Java program did not write %s\n' "${probe_file}" >&2
        return 1
    fi

    if [[ "$(<"${probe_file}")" != "${expected}" ]]; then
        printf 'FAIL: probe output mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "$(<"${probe_file}")" >&2
        return 1
    fi

    printf 'PASS: ant compiled Java sources and ran the class writing %s\n' "${expected}"
}

main() {
    local failures=0

    if ! WORK_DIR="$(mktemp -d)"; then
        printf 'FAIL: unable to create temporary work directory\n' >&2
        return 1
    fi

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_build_java_project; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
