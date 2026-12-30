#!/bin/bash
# KunpengTest: version-evidence=upstream
#
# The Meraculous 2.2.6 source tarball does not install an accurate 2.2.6
# version string: meraculous.pl embeds a stale "Version 2.2.5.1" identifier.
# The release version is therefore established upstream from the pinned
# Meraculous-v2.2.6 artifact, while this script verifies the installed CLI
# wrapper, the core assembly pipeline, and real assembly-statistics tools
# inside the container.

set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

MERACULOUS_BIN_DIR="/usr/local/bin"
RUN_MERACULOUS="${MERACULOUS_BIN_DIR}/run_meraculous.sh"
FASTA_STATS="${MERACULOUS_BIN_DIR}/fasta_stats"
N50_PL="${MERACULOUS_BIN_DIR}/N50.pl"
WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

test_cli_entrypoint() {
    local output rc

    if [[ ! -x "${RUN_MERACULOUS}" ]]; then
        printf 'FAIL: CLI wrapper not executable: %s\n' "${RUN_MERACULOUS}" >&2
        return 1
    fi

    if output="$("${RUN_MERACULOUS}" -v 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: %s -v exited %s: %s\n' \
            "${RUN_MERACULOUS}" "${rc}" "${output}" >&2
        return 1
    fi

    if [[ "${output}" != *"meraculous.pl (Version "* ]]; then
        printf 'FAIL: CLI wrapper did not report meraculous.pl metadata: %s\n' \
            "${output}" >&2
        return 1
    fi

    if [[ "${output}" != *"Author: Eugene Goltsman, Isaac Ho"* ]]; then
        printf 'FAIL: CLI wrapper version output missing expected author line: %s\n' \
            "${output}" >&2
        return 1
    fi

    printf 'PASS: CLI wrapper loads meraculous.pl and reports its metadata\n'
}

test_fasta_stats() {
    local fasta output rc line
    local -a expected_lines=(
        "Main genome scaffold total: 1"
        "Main genome contig total:   2"
        "Main genome scaffold sequence total: 2.0 KB"
        "Main genome contig sequence total:   2.0 KB (->  0.5% gap)"
        "Main genome scaffold N/L50: 1/2.0 KB"
        "Main genome contig N/L50:   1/1.0 KB"
    )

    if [[ ! -x "${FASTA_STATS}" ]]; then
        printf 'FAIL: fasta_stats binary not executable: %s\n' "${FASTA_STATS}" >&2
        return 1
    fi

    fasta="${WORK_DIR}/assembly.fa"
    {
        printf '>scaffold1\n'
        printf 'A%.0s' {1..1000}
        printf 'N%.0s' {1..10}
        printf 'C%.0s' {1..1000}
        printf '\n'
    } > "${fasta}"

    if output="$("${FASTA_STATS}" "${fasta}" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: fasta_stats exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    for line in "${expected_lines[@]}"; do
        if ! grep -Fqx -- "${line}" <<< "${output}"; then
            printf 'FAIL: fasta_stats output missing expected line <%s>\n' \
                "${line}" >&2
            printf 'fasta_stats output:\n%s\n' "${output}" >&2
            return 1
        fi
    done

    printf 'PASS: fasta_stats computed scaffold/contig totals, gap and N/L50\n'
}

test_n50_utility() {
    local fasta output rc expected

    if [[ ! -x "${N50_PL}" ]]; then
        printf 'FAIL: N50.pl not executable: %s\n' "${N50_PL}" >&2
        return 1
    fi

    fasta="${WORK_DIR}/n50.fa"
    cat > "${fasta}" <<'FASTA_EOF'
>seqA
AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
>seqB
CCCCCCCCCCCCCCCCCCCCCCCCCCCCCC
FASTA_EOF

    if output="$("${N50_PL}" "${fasta}" 0 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: N50.pl exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    expected=$'1\tseqA\t60\t60\t0.666666666666667\t\n2\tseqB\t30\t90\t1\t'
    if [[ "${output}" != "${expected}" ]]; then
        printf 'FAIL: N50.pl output mismatch\n' >&2
        printf 'expected:\n%s\n' "${expected}" >&2
        printf 'actual:\n%s\n' "${output}" >&2
        return 1
    fi

    printf 'PASS: N50.pl ranked sequences and reported cumulative lengths\n'
}

test_assembly_pipeline() {
    local fastq config run_dir uutigs output rc stats
    local contig_count total_bases

    fastq="${WORK_DIR}/reads.fastq"
    config="${WORK_DIR}/meraculous.conf"
    run_dir="${WORK_DIR}/assembly_run"

    if ! perl - "${fastq}" <<'PERL_EOF'
use strict;
use warnings;

my $out = shift @ARGV;
my $genome_len = 1200;
my $read_len = 150;
my $fragment_len = 400;
my $seed = 20240101;
my @bases;
for (1 .. $genome_len) {
    $seed = ($seed * 1103515245 + 12345) % 2147483648;
    push @bases, substr("ACGT", int($seed / 65536) % 4, 1);
}
my $genome = join('', @bases);
my $revcomp = sub {
    my $s = shift;
    $s = reverse $s;
    $s =~ tr/ACGT/TGCA/;
    return $s;
};
my $quality = 'A' x $read_len;
open(my $fh, '>', $out) or die "cannot open $out: $!";
my $pair = 0;
for (my $pos = 0; $pos <= $genome_len - $fragment_len; $pos += 2) {
    $pair++;
    my $r1 = substr($genome, $pos, $read_len);
    my $r2 = $revcomp->(substr($genome, $pos + $fragment_len - $read_len, $read_len));
    printf $fh "\@pair%04d/1\n%s\n+\n%s\n\@pair%04d/2\n%s\n+\n%s\n",
        $pair, $r1, $quality, $pair, $r2, $quality;
}
close $fh;
PERL_EOF
    then
        printf 'FAIL: unable to generate synthetic paired FASTQ fixture\n' >&2
        return 1
    fi

    cat > "${config}" <<CONF_EOF
lib_seq ${fastq} SIM 400 20 150 0 0 1 0 0 0 0
genome_size 0.0000012
num_prefix_blocks 1
mer_size 21
diploid_mode 0
local_num_procs 1
min_depth_cutoff 5
min_mercount_to_report 2
no_read_validation 0
use_cluster 0
CONF_EOF

    if output="$("${RUN_MERACULOUS}" -c "${config}" -dir "${run_dir}" \
            -stop meraculous_contigs 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: Meraculous assembly pipeline exited %s\n' "${rc}" >&2
        printf 'pipeline output:\n%s\n' "${output}" >&2
        if [[ -f "${run_dir}/log/errors.log" ]]; then
            printf 'errors.log:\n' >&2
            cat "${run_dir}/log/errors.log" >&2
        fi
        return 1
    fi

    uutigs="${run_dir}/meraculous_contigs/UUtigs.fa"
    if [[ ! -s "${uutigs}" ]]; then
        printf 'FAIL: assembly pipeline did not produce contigs: %s\n' \
            "${uutigs}" >&2
        printf 'pipeline output:\n%s\n' "${output}" >&2
        return 1
    fi

    stats="$(perl -e '
        my ($count, $bases) = (0, 0);
        while (<>) {
            chomp;
            if (/^>/) { $count++; }
            else { $bases += length($_); }
        }
        print "$count $bases\n";
    ' "${uutigs}")" || {
        printf 'FAIL: unable to parse assembled contigs: %s\n' "${uutigs}" >&2
        return 1
    }
    read -r contig_count total_bases <<< "${stats}"

    if (( contig_count < 1 )) || (( total_bases < 1000 )); then
        printf 'FAIL: assembled contig output too small: contigs=%s bases=%s\n' \
            "${contig_count}" "${total_bases}" >&2
        printf 'UUtigs.fa:\n' >&2
        cat "${uutigs}" >&2
        return 1
    fi

    printf 'PASS: Meraculous assembly pipeline produced %s contigs totaling %s bases\n' \
        "${contig_count}" "${total_bases}"
}

main() {
    local failures=0

    if ! WORK_DIR="$(mktemp -d)"; then
        printf 'FAIL: unable to create temporary work directory\n' >&2
        return 1
    fi

    if ! test_cli_entrypoint; then
        failures=$((failures + 1))
    fi
    if ! test_fasta_stats; then
        failures=$((failures + 1))
    fi
    if ! test_n50_utility; then
        failures=$((failures + 1))
    fi
    if ! test_assembly_pipeline; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
