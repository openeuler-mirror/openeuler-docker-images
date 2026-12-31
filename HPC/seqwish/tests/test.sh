#!/bin/bash
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

BINARY="seqwish"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

ensure_work_dir() {
    if [[ -z "${WORK_DIR}" ]]; then
        WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/seqwish-test.XXXXXX")"
    fi
}

reverse_complement() {
    local seq="$1" out="" i c

    for ((i = ${#seq} - 1; i >= 0; i--)); do
        c="${seq:i:1}"
        case "${c}" in
            A) out+="T" ;;
            C) out+="G" ;;
            G) out+="C" ;;
            T) out+="A" ;;
            a) out+="t" ;;
            c) out+="g" ;;
            g) out+="c" ;;
            t) out+="a" ;;
            *) out+="${c}" ;;
        esac
    done
    printf '%s' "${out}"
}

test_version() {
    local output rc first rest hash

    if ! command -v "${BINARY}" >/dev/null 2>&1; then
        printf 'FAIL: binary not found in PATH: %s\n' "${BINARY}" >&2
        return 1
    fi

    if output="$("${BINARY}" --version 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: %s --version exited %s: %s\n' \
            "${BINARY}" "${rc}" "${output}" >&2
        return 1
    fi

    first="${output%%$'\n'*}"
    if [[ "${first}" != "seqwish v${EXPECTED_VERSION}-0-g"* ]]; then
        printf 'FAIL: unexpected version output: expected prefix=<seqwish v%s-0-g> actual=<%s>\n' \
            "${EXPECTED_VERSION}" "${first}" >&2
        return 1
    fi

    rest="${first#"seqwish v${EXPECTED_VERSION}-0-g"}"
    if [[ ! "${rest}" =~ ^[0-9a-f]{4,}$ ]]; then
        printf 'FAIL: version git-describe suffix is not a commit hash: actual=<%s>\n' \
            "${first}" >&2
        return 1
    fi
    hash="${rest}"

    printf 'PASS: exact version %s (git describe %s-0-g%s)\n' \
        "${EXPECTED_VERSION}" "v${EXPECTED_VERSION}" "${hash}"
}

test_graph_induction() {
    local fasta paf gfa output rc
    local kind a b c d e
    local header="" n_segments=0 total_segment_len=0
    local -A segments=()
    local -A paths=()
    local -A links=()
    local seq1_path="" seq2_path=""
    local reconstructed expected_step step node_id orient seq_text
    local prev_id="" prev_orient="" cur_id="" cur_orient=""
    local -a steps=()

    ensure_work_dir
    fasta="${WORK_DIR}/sequences.fa"
    paf="${WORK_DIR}/alignments.paf"
    gfa="${WORK_DIR}/output.gfa"

    printf '>seq1\nACGTACGT\n>seq2\nACGTTCGT\n' > "${fasta}"
    printf 'seq1\t8\t0\t8\t+\tseq2\t8\t0\t8\t7\t8\t60\tcg:Z:4M1X3M\n' > "${paf}"

    if output="$("${BINARY}" -s "${fasta}" -p "${paf}" -g "${gfa}" -t 1 -b "${WORK_DIR}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: %s graph induction exited %s:\n%s\n' \
            "${BINARY}" "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -s "${gfa}" ]]; then
        printf 'FAIL: %s did not write a non-empty GFA to %s\n' \
            "${BINARY}" "${gfa}" >&2
        return 1
    fi

    while IFS=$'\t' read -r kind a b c d e || [[ -n "${kind}" ]]; do
        case "${kind}" in
            H)
                header="${a}"
                ;;
            S)
                if [[ -z "${a}" || -z "${b}" ]]; then
                    printf 'FAIL: malformed S line in GFA: S\t%s\t%s\n' "${a}" "${b}" >&2
                    return 1
                fi
                segments["${a}"]="${b}"
                n_segments=$((n_segments + 1))
                total_segment_len=$((total_segment_len + ${#b}))
                ;;
            L)
                links["${a}:${b}:${c}:${d}"]=1
                ;;
            P)
                paths["${a}"]="${b}"
                ;;
        esac
    done < "${gfa}"

    if [[ "${header}" != "VN:Z:1.0" ]]; then
        printf 'FAIL: missing or unexpected GFA header: expected=<H\tVN:Z:1.0> actual=<H\t%s>\n' \
            "${header}" >&2
        return 1
    fi

    if (( n_segments != 4 )); then
        printf 'FAIL: expected 4 compacted segments for the SNP graph, got %s\n' \
            "${n_segments}" >&2
        cat "${gfa}" >&2
        return 1
    fi

    if (( total_segment_len != 9 )); then
        printf 'FAIL: expected total graph length 9, got %s\n' \
            "${total_segment_len}" >&2
        cat "${gfa}" >&2
        return 1
    fi

    if [[ -z "${paths[seq1]:-}" || -z "${paths[seq2]:-}" ]]; then
        printf 'FAIL: GFA is missing seq1 or seq2 path records\n' >&2
        cat "${gfa}" >&2
        return 1
    fi

    seq1_path="${paths[seq1]}"
    seq2_path="${paths[seq2]}"

    for step in "seq1:${seq1_path}" "seq2:${seq2_path}"; do
        local path_name="${step%%:*}"
        local path_value="${step#*:}"
        local reconstructed_seq=""

        IFS=',' read -r -a steps <<< "${path_value}"
        if (( ${#steps[@]} == 0 )); then
            printf 'FAIL: empty path for %s\n' "${path_name}" >&2
            return 1
        fi

        prev_id=""
        prev_orient=""
        for step in "${steps[@]}"; do
            orient="${step: -1}"
            node_id="${step%?}"
            if [[ -z "${segments[${node_id}]:-}" ]]; then
                printf 'FAIL: path %s references unknown segment %s\n' \
                    "${path_name}" "${node_id}" >&2
                return 1
            fi
            seq_text="${segments[${node_id}]}"
            if [[ "${orient}" == "-" ]]; then
                seq_text="$(reverse_complement "${seq_text}")"
            elif [[ "${orient}" != "+" ]]; then
                printf 'FAIL: path %s has invalid orientation %s on segment %s\n' \
                    "${path_name}" "${orient}" "${node_id}" >&2
                return 1
            fi
            reconstructed_seq+="${seq_text}"

            if [[ -n "${prev_id}" ]]; then
                if [[ -z "${links[${prev_id}:${prev_orient}:${node_id}:${orient}]:-}" ]]; then
                    printf 'FAIL: missing GFA link %s%s -> %s%s required by path %s\n' \
                        "${prev_id}" "${prev_orient}" "${node_id}" "${orient}" "${path_name}" >&2
                    cat "${gfa}" >&2
                    return 1
                fi
            fi
            prev_id="${node_id}"
            prev_orient="${orient}"
        done

        if [[ "${path_name}" == "seq1" ]]; then
            reconstructed="${reconstructed_seq}"
            if [[ "${reconstructed}" != "ACGTACGT" ]]; then
                printf 'FAIL: seq1 path spells <%s>, expected <ACGTACGT>\n' \
                    "${reconstructed}" >&2
                cat "${gfa}" >&2
                return 1
            fi
        else
            reconstructed="${reconstructed_seq}"
            if [[ "${reconstructed}" != "ACGTTCGT" ]]; then
                printf 'FAIL: seq2 path spells <%s>, expected <ACGTTCGT>\n' \
                    "${reconstructed}" >&2
                cat "${gfa}" >&2
                return 1
            fi
        fi
    done

    printf 'PASS: induced GFA graph with %s segments, %s links and both input paths spelled correctly\n' \
        "${n_segments}" "${#links[@]}"
}

main() {
    local failures=0

    if ! test_version; then
        failures=$((failures + 1))
    fi
    if ! test_graph_induction; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
