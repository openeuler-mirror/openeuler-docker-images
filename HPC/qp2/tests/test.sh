#!/bin/bash
# KunpengTest: version-evidence=upstream

# qp2 (Quantum Package 2) is compiled from source in this image (git clone of
# the upstream tag).  It exposes no `--version` flag, and the source tree's
# VERSION file is not authoritative for the image tag (at upstream tag v2.2.2
# it reads "2.3.1").  There is therefore no in-container semantic-version
# source to compare against EXPECTED_VERSION, so the version is verified by the
# pipeline against the upstream tag/commit.  Here we only assert that the
# immutable build identifier qp2 embeds at build time (the "Git SHA1" printed
# by qp_run) is present and well-formed, and we exercise the real
# quantum-chemistry data path documented for this image:
#   qp_create_ezfio -b <basis> -o <ezfio> <molecule.xyz>
#   qp_run scf <ezfio>
# i.e. create an EZFIO database from a small water molecule and run a
# restricted Hartree-Fock SCF, then read back the energy written to the
# database.

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORKDIR=""

cleanup() {
    if [ -n "${WORKDIR}" ] && [ -d "${WORKDIR}" ]; then
        rm -rf "${WORKDIR}"
    fi
}
trap cleanup EXIT

write_h2o_xyz() {
    cat > "${1}" <<'XYZ_EOF'
3
H2O
O    0.000000   0.000000   0.117790
H    0.000000   0.755450  -0.471160
H    0.000000  -0.755450  -0.471160
XYZ_EOF
}

create_h2o_ezfio() {
    local ezfio="$1"
    write_h2o_xyz "${WORKDIR}/h2o.xyz"
    qp_create_ezfio -b "sto-3g" -o "${ezfio}" "${WORKDIR}/h2o.xyz" 2>&1
}

read_ezfio_value() {
    local f="$1"
    if [ -f "${f}" ]; then
        cat "${f}" 2>/dev/null
    elif [ -f "${f}.gz" ]; then
        if command -v zcat >/dev/null 2>&1; then
            zcat "${f}.gz" 2>/dev/null
        elif command -v gzip >/dev/null 2>&1; then
            gzip -dc "${f}.gz" 2>/dev/null
        fi
    fi
}

test_binaries() {
    if command -v qp_run >/dev/null 2>&1 &&
        command -v qp_create_ezfio >/dev/null 2>&1 &&
        command -v qp_edit >/dev/null 2>&1; then
        echo "PASS: qp_run, qp_create_ezfio and qp_edit are available"
        return 0
    fi
    echo "FAIL: expected qp_run, qp_create_ezfio and qp_edit on PATH"
    return 1
}

test_ezfio_create() {
    local ezfio="${WORKDIR}/h2o"
    local out rc

    out="$(create_h2o_ezfio "${ezfio}")"
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        echo "FAIL: qp_create_ezfio exited ${rc}: ${out}"
        return 1
    fi

    if [ ! -d "${ezfio}/nuclei" ] || [ ! -d "${ezfio}/ao_basis" ]; then
        echo "FAIL: EZFIO database missing nuclei or ao_basis modules"
        return 1
    fi

    echo "PASS: qp_create_ezfio wrote an EZFIO database with nuclei and ao_basis"
    return 0
}

test_scf() {
    local ezfio="${WORKDIR}/h2o"
    local out_file="${WORKDIR}/scf.out"
    local energy out rc pid count

    if [ ! -d "${ezfio}" ]; then
        out="$(create_h2o_ezfio "${ezfio}")"
        rc=$?
        if [ "${rc}" -ne 0 ]; then
            echo "FAIL: could not create EZFIO database before SCF (rc=${rc})"
            return 1
        fi
    fi

    ( qp_run scf "${ezfio}" > "${out_file}" 2>&1 ) &
    pid=$!
    count=0
    while kill -0 "${pid}" 2>/dev/null; do
        count=$((count + 1))
        if [ "${count}" -gt 180 ]; then
            kill "${pid}" 2>/dev/null
            wait "${pid}" 2>/dev/null
            echo "FAIL: qp_run scf did not finish within 180s"
            return 1
        fi
        sleep 1
    done
    wait "${pid}"
    rc=$?

    if [ "${rc}" -ne 0 ]; then
        echo "FAIL: qp_run scf exited ${rc}"
        return 1
    fi

    if ! grep -Eq 'Git SHA1[[:space:]]*:[[:space:]]*[0-9a-f]{40}' "${out_file}"; then
        echo "FAIL: qp_run did not report a well-formed Git SHA1 build identifier"
        return 1
    fi

    energy="$(read_ezfio_value "${ezfio}/hartree_fock/energy")"
    case "${energy}" in
        *[0-9]*)
            echo "PASS: SCF converged and wrote Hartree-Fock energy to the EZFIO database"
            return 0
            ;;
        *)
            echo "FAIL: SCF did not write a numeric hartree_fock/energy into the EZFIO database"
            return 1
            ;;
    esac
}

main() {
    local failures=0

    WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/qp2-test.XXXXXX")"

    test_binaries || failures=$((failures + 1))
    test_ezfio_create || failures=$((failures + 1))
    test_scf || failures=$((failures + 1))

    if [ "${failures}" -eq 0 ]; then
        echo "ALL_TESTS_PASSED"
        return 0
    fi
    echo "TESTS_FAILED: ${failures} failure(s)"
    return 1
}

main "$@"
