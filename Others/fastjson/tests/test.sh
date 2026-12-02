#!/bin/bash
# KunpengTest functional test for fastjson (fastjson2 library).
#
# CI executes this file inside the image under test with --entrypoint bash and
# the script directory mounted read-only at /tmp/eptest. Injected env vars:
# EXPECTED_VERSION, DOCKER_NAMESPACE, DOCKER_PACKAGE, DOCKER_TAG, DOCKER_IMAGE.
#
# fastjson2 is a Java JSON library. The image ships the library jar under a
# local Maven repository plus a pre-compiled demo. Tests below read the real
# release-artifact version from the jar and exercise a serialize/deserialize
# round-trip through the actual JSON API.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORKDIR=""

cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

find_fastjson_jar() {
    local d jar
    for d in "${HOME}/.m2/repository/com/alibaba/fastjson2/fastjson2" \
             "/root/.m2/repository/com/alibaba/fastjson2/fastjson2"; do
        [ -d "${d}" ] || continue
        jar="$(find "${d}" -name 'fastjson2-*.jar' -print 2>/dev/null | head -n 1)"
        if [ -n "${jar}" ]; then
            printf '%s\n' "${jar}"
            return 0
        fi
    done
    return 1
}

jar_version() {
    local jar="$1" ver tmp props base
    tmp="$(mktemp -d)"
    ( cd "${tmp}" && jar xf "${jar}" META-INF/maven/com.alibaba.fastjson2/fastjson2/pom.properties ) 2>/dev/null
    props="${tmp}/META-INF/maven/com.alibaba.fastjson2/fastjson2/pom.properties"
    if [ -f "${props}" ]; then
        ver="$(grep -m1 '^version=' "${props}" | cut -d= -f2-)"
    fi
    rm -rf "${tmp}"
    if [ -z "${ver}" ]; then
        base="${jar##*/}"
        case "${base}" in
            fastjson2-*.jar)
                ver="${base#fastjson2-}"
                ver="${ver%.jar}"
                ;;
        esac
    fi
    printf '%s\n' "${ver}"
}

test_version() {
    local jar ver
    jar="$(find_fastjson_jar 2>/dev/null || true)"
    if [ -z "${jar}" ]; then
        printf 'FAIL: fastjson2 jar not found in local maven repository\n'
        return 1
    fi
    ver="$(jar_version "${jar}")"
    if [ -n "${ver}" ] && [ "${ver}" = "${EXPECTED_VERSION}" ]; then
        printf 'PASS: fastjson2 version %s\n' "${ver}"
        return 0
    fi
    printf 'FAIL: expected fastjson2 version %s, got %s\n' "${EXPECTED_VERSION}" "${ver:-<unknown>}"
    return 1
}

test_core_function() {
    local jar dir src out compile_out
    jar="$(find_fastjson_jar 2>/dev/null || true)"
    if [ -z "${jar}" ]; then
        printf 'FAIL: fastjson2 jar not found for functional check\n'
        return 1
    fi
    dir="$(mktemp -d)"
    WORKDIR="${dir}"
    src="${dir}/FastjsonProbe.java"
    cat > "${src}" <<'JAVA'
import com.alibaba.fastjson2.JSON;

public class FastjsonProbe {
    public static class Item {
        public String name;
        public int value;
        public Item() {}
    }
    public static void main(String[] args) {
        Item item = new Item();
        item.name = "probe";
        item.value = 42;
        String json = JSON.toJSONString(item);
        Item back = JSON.parseObject(json, Item.class);
        System.out.println("FASTJSON2_PROBE_OK");
        System.out.println("name=" + back.name);
        System.out.println("value=" + back.value);
    }
}
JAVA
    if ! compile_out="$(javac -cp "${jar}" -d "${dir}" "${src}" 2>&1)"; then
        printf 'FAIL: failed to compile fastjson2 probe: %s\n' \
            "$(printf '%s' "${compile_out}" | tr '\n' ' ' | cut -c1-200)"
        rm -rf "${dir}"
        WORKDIR=""
        return 1
    fi
    out="$(java -cp "${dir}:${jar}" FastjsonProbe 2>&1 || true)"
    rm -rf "${dir}"
    WORKDIR=""
    if printf '%s' "${out}" | grep -q 'FASTJSON2_PROBE_OK' \
        && printf '%s' "${out}" | grep -q 'name=probe' \
        && printf '%s' "${out}" | grep -q 'value=42'; then
        printf 'PASS: fastjson2 serialize/deserialize round-trip\n'
        return 0
    fi
    printf 'FAIL: round-trip mismatch, got: %s\n' \
        "$(printf '%s' "${out}" | tr '\n' ' ' | cut -c1-200)"
    return 1
}

main() {
    local failures=0
    test_version || failures=$((failures + 1))
    test_core_function || failures=$((failures + 1))
    if [ "${failures}" -eq 0 ]; then
        printf 'ALL_TESTS_PASSED\n'
        return 0
    fi
    printf 'TESTS_FAILED: %s failure(s)\n' "${failures}"
    return 1
}

main "$@"