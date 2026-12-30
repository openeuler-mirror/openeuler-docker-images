#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="mpb"
WORK_DIR=""
APP_PID=""

cleanup() {
    if [[ -n "${APP_PID}" ]]; then
        kill "${APP_PID}" 2>/dev/null
        wait "${APP_PID}" 2>/dev/null
    fi
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_version() {
    local output rc first_line actual_version expected_line

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found: %s\n' "${BINARY}" >&2
        return 1
    fi

    if output="$("${BINARY}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: "mpb --version" exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    first_line="${output%%$'\n'*}"
    actual_version="${first_line#mpb }"
    actual_version="${actual_version%%,*}"
    expected_line="mpb ${EXPECTED_VERSION}, Copyright (C) 1999-2012, MIT"
    if [ "${actual_version}" != "${EXPECTED_VERSION}" ]; then
        printf 'FAIL: version mismatch: expected=<%s> actual=<%s> output=<%s>\n' \
            "${EXPECTED_VERSION}" "${actual_version}" "${first_line}" >&2
        return 1
    fi
    if [[ "${first_line}" != "${expected_line}" ]]; then
        printf 'FAIL: version line mismatch: expected=<%s> actual=<%s>\n' \
            "${expected_line}" "${first_line}" >&2
        return 1
    fi

    printf 'PASS: exact version: %s\n' "${first_line}"
}

write_control_file() {
    local ctl="$1"

    cat > "${ctl}" <<'CTL'
; 1d quarter-wave stack test from MPB examples/check.ctl, with a
; tolerance suitable for comparing computed eigenfrequencies across arches.
(set! geometry (list (make cylinder (material (make dielectric (epsilon 9.0)))
                           (center 0) (axis 1)
                           (radius infinity) (height 0.25))))
(set! k-points (interpolate 4 (list (vector3 0 0 0) (vector3 0.5 0 0))))
(set! grid-size (vector3 32 1 1))
(set! num-bands 8)

(define expected-freqs
  '((0.0 0.666384282528928 0.666667518031881 1.33099337665679 1.33336087672839 1.99161980173015 2.00024302642565 2.6450937852083)
    (0.0574931097997446 0.608787973096119 0.724373977055668 1.2735966394103 1.39097797892597 1.93584941706027 2.05633589084836 2.59377005482918)
    (0.113352271592983 0.552761237115776 0.780756082813777 1.21672824612875 1.44856381682192 1.87756171149864 2.11568713317692 2.53392260905135)
    (0.164802158007456 0.501201811770545 0.832987385247272 1.16417795261225 1.50250265212664 1.82314371802974 2.17224997337128 2.47690271740002)
    (0.205536502065922 0.460405353660882 0.8747810869492 1.12220337812548 1.54664162749105 1.77873062187023 2.22033216569935 2.42854622021095)
    (0.22245099319197 0.443470718153721 0.89236781440248 1.10455805248897 1.56579373692671 1.75948932731251 2.24248043100853 2.40631190043537)))

(define (check-freqs expected actual)
  (if (not (= (length expected) (length actual)))
      (error "k-point count mismatch" (length expected) (length actual)))
  (let loop-k ((ek expected) (ak actual) (ik 1))
    (if (null? ek)
        (print "FREQ_CHECK: PASSED\n")
        (begin
          (if (not (= (length (car ek)) (length (car ak))))
              (error "band count mismatch at k-point" ik
                     (length (car ek)) (length (car ak))))
          (let loop-b ((eb (car ek)) (ab (car ak)) (ib 1))
            (if (null? eb)
                #t
                (if (> (abs (- (car eb) (car ab))) 1e-3)
                    (error "frequency mismatch at k-point" ik "band" ib
                           "expected" (car eb) "actual" (car ab))
                    (loop-b (cdr eb) (cdr ab) (+ ib 1)))))
          (loop-k (cdr ek) (cdr ak) (+ ik 1))))))

(run-tm)
(check-freqs expected-freqs all-freqs)
(run-te)
(check-freqs expected-freqs all-freqs)
CTL
}

run_mpb() {
    local log="$1"
    local waited=0 max_wait=120 rc

    (
        cd "${WORK_DIR}" || exit 1
        exec "${BINARY}" bragg.ctl
    ) > "${log}" 2>&1 &
    APP_PID=$!

    while kill -0 "${APP_PID}" 2>/dev/null; do
        if (( waited >= max_wait )); then
            kill "${APP_PID}" 2>/dev/null
            wait "${APP_PID}" 2>/dev/null
            APP_PID=""
            printf 'FAIL: mpb calculation did not finish within %ss\n' "${max_wait}" >&2
            return 124
        fi
        sleep 1
        waited=$((waited + 1))
    done

    wait "${APP_PID}"
    rc=$?
    APP_PID=""
    return "${rc}"
}

test_core_function() {
    local ctl log output rc

    WORK_DIR="$(mktemp -d)"
    ctl="${WORK_DIR}/bragg.ctl"
    log="${WORK_DIR}/mpb.log"
    write_control_file "${ctl}"

    if run_mpb "${log}"; then
        :
    else
        rc=$?
        output="$(<"${log}")"
        printf 'FAIL: "mpb bragg.ctl" exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if ! grep -q '^FREQ_CHECK: PASSED$' "${log}"; then
        output="$(<"${log}")"
        printf 'FAIL: band frequency check did not pass; output=<%s>\n' "${output}" >&2
        return 1
    fi

    if [[ "$(grep -c '^FREQ_CHECK: PASSED$' "${log}")" -ne 2 ]]; then
        output="$(<"${log}")"
        printf 'FAIL: expected TM and TE frequency checks to pass; output=<%s>\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: MPB computed 1d quarter-wave stack TM/TE bands matching reference frequencies\n'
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
