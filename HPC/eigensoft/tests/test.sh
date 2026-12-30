#!/bin/bash
# KunpengTest: version-evidence=upstream
set -uo pipefail

: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"

WORK_DIR=""

cleanup() {
    if [[ -n "${WORK_DIR}" && -d "${WORK_DIR}" ]]; then
        rm -rf "${WORK_DIR}"
    fi
}
trap cleanup EXIT

write_convertf_inputs() {
    local dir="$1"

    cat > "${dir}/example.ped" <<'EOF'
     1      SAMPLE0 0 0 2 2  1 2  3 3  1 1  1 1  3 3  1 1  3 3
     2      SAMPLE1 0 0 1 2  1 2  1 3  1 4  1 1  1 3  1 1  3 3
     3      SAMPLE2 0 0 2 1  1 2  1 1  1 4  1 2  1 3  1 4  3 4
     4      SAMPLE3 0 0 1 1  2 2  1 3  4 4  2 2  1 1  1 4  3 4
     5      SAMPLE4 0 0 2 1  2 2  1 1  1 4  2 2  1 1  1 4  4 4
EOF

    cat > "${dir}/example.pedsnp" <<'EOF'
11       rs0000     0.000000            0 A C
11       rs1111     0.001000       100000 A G
11       rs2222     0.002000       200000 A T
11       rs3333     0.003000       300000 C A
11       rs4444     0.004000       400000 G A
11       rs5555     0.005000       500000 T A
11       rs6666     0.006000       600000 G T
EOF

    cat > "${dir}/example.pedind" <<'EOF'
     1      SAMPLE0 0 0 2 2
     2      SAMPLE1 0 0 1 2
     3      SAMPLE2 0 0 2 1
     4      SAMPLE3 0 0 1 1
     5      SAMPLE4 0 0 2 1
EOF
}

test_convertf_ped_to_eigenstrat() {
    local dir rc output actual expected
    local genotype_file snp_file ind_file

    dir="${WORK_DIR}/convertf"
    mkdir -p "${dir}"
    write_convertf_inputs "${dir}"

    cat > "${dir}/par.PED.EIGENSTRAT" <<EOF
genotypename:    ${dir}/example.ped
snpname:         ${dir}/example.pedsnp
indivname:       ${dir}/example.pedind
outputformat:    EIGENSTRAT
genooutfilename: ${dir}/out.geno
snpoutfilename:  ${dir}/out.snp
indoutfilename:  ${dir}/out.ind
familynames:     NO
EOF

    if output="$(convertf -p "${dir}/par.PED.EIGENSTRAT" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: convertf PED->EIGENSTRAT exited %s: %s\n' \
            "${rc}" "${output}" >&2
        return 1
    fi

    genotype_file="${dir}/out.geno"
    snp_file="${dir}/out.snp"
    ind_file="${dir}/out.ind"

    if [[ ! -f "${genotype_file}" || ! -f "${snp_file}" || ! -f "${ind_file}" ]]; then
        printf 'FAIL: convertf did not create all EIGENSTRAT outputs in %s\n' \
            "${dir}" >&2
        return 1
    fi

    expected=$'11100\n01212\n21101\n00122\n21100\n00111\n22110'
    actual="$(<"${genotype_file}")"
    if [[ "${actual}" != "${expected}" ]]; then
        printf 'FAIL: convertf genotype output mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${actual}" >&2
        return 1
    fi

    actual=""
    while IFS= read -r line || [[ -n "${line}" ]]; do
        if [[ -z "${line}" ]]; then
            continue
        fi
        read -r -a fields <<< "${line}"
        if (( ${#fields[@]} != 6 )); then
            printf 'FAIL: convertf snp row expected 6 fields: <%s>\n' \
                "${line}" >&2
            return 1
        fi
        normalized="${fields[0]} ${fields[1]} ${fields[2]} ${fields[3]} ${fields[4]} ${fields[5]}"
        actual="${actual:+${actual}|}${normalized}"
    done < "${snp_file}"
    expected='rs0000 11 0 0 A C|rs1111 11 0.001000 100000 A G|rs2222 11 0.002000 200000 A T|rs3333 11 0.003000 300000 C A|rs4444 11 0.004000 400000 G A|rs5555 11 0.005000 500000 T A|rs6666 11 0.006000 600000 G T'
    if [[ "${actual}" != "${expected}" ]]; then
        printf 'FAIL: convertf snp metadata mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${actual}" >&2
        return 1
    fi

    actual=""
    while IFS= read -r line || [[ -n "${line}" ]]; do
        if [[ -z "${line}" ]]; then
            continue
        fi
        read -r -a fields <<< "${line}"
        if (( ${#fields[@]} != 3 )); then
            printf 'FAIL: convertf ind row expected 3 fields: <%s>\n' \
                "${line}" >&2
            return 1
        fi
        normalized="${fields[0]} ${fields[1]} ${fields[2]}"
        actual="${actual:+${actual}|}${normalized}"
    done < "${ind_file}"
    expected='SAMPLE0 F Case|SAMPLE1 M Case|SAMPLE2 F Control|SAMPLE3 M Control|SAMPLE4 F Control'
    if [[ "${actual}" != "${expected}" ]]; then
        printf 'FAIL: convertf individual metadata mismatch: expected=<%s> actual=<%s>\n' \
            "${expected}" "${actual}" >&2
        return 1
    fi

    printf 'PASS: convertf converted 7 SNPs x 5 samples from PED to EIGENSTRAT\n'
}

test_smartpca_on_converted_data() {
    local dir rc output evec_file eval_file

    dir="${WORK_DIR}/smartpca"
    mkdir -p "${dir}"

    cat > "${dir}/example.geno" <<'EOF'
11100
01212
21101
00122
21100
00111
22110
EOF

    cat > "${dir}/example.snp" <<'EOF'
              rs0000  11        0.000000               0 A C
              rs1111  11        0.001000          100000 A G
              rs2222  11        0.002000          200000 A T
              rs3333  11        0.003000          300000 C A
              rs4444  11        0.004000          400000 G A
              rs5555  11        0.005000          500000 T A
              rs6666  11        0.006000          600000 G T
EOF

    cat > "${dir}/example.ind" <<'EOF'
             SAMPLE0 F       Case
             SAMPLE1 M       Case
             SAMPLE2 F    Control
             SAMPLE3 M    Control
             SAMPLE4 F    Control
EOF

    evec_file="${dir}/out.evec"
    eval_file="${dir}/out.eval"
    cat > "${dir}/par.pca" <<EOF
genotypename: ${dir}/example.geno
snpname:      ${dir}/example.snp
indivname:    ${dir}/example.ind
evecoutname:  ${evec_file}
evaloutname:  ${eval_file}
numoutevec:   2
numoutlieriter: 0
blgsize: 0.001
EOF

    if output="$(smartpca -p "${dir}/par.pca" 2>&1)"; then
        :
    else
        rc=$?
        printf 'FAIL: smartpca exited %s: %s\n' "${rc}" "${output}" >&2
        return 1
    fi

    if [[ ! -f "${evec_file}" || ! -f "${eval_file}" ]]; then
        printf 'FAIL: smartpca did not create evec/eval outputs in %s\n' \
            "${dir}" >&2
        return 1
    fi

    if ! perl - "${evec_file}" "${eval_file}" <<'PERL'
use strict;
use warnings;

sub fail {
    my ($message) = @_;
    die "FAIL: smartpca ${message}\n";
}

my ($evec_file, $eval_file) = @ARGV;

open my $ev, '<', $eval_file
    or fail("cannot open eval file: $!");
my @evals;
while (my $line = <$ev>) {
    chomp $line;
    next if $line =~ /^\s*$/;
    if ($line !~ /^\s*(-?\d+\.\d+)\s*$/) {
        fail("eval line is not numeric: <$line>");
    }
    push @evals, 0.0 + $1;
}
close $ev;
fail("eval expected 5 eigenvalues, got " . scalar(@evals))
    unless @evals == 5;
for my $i (1 .. $#evals) {
    if ($evals[$i] > $evals[$i - 1] + 1.0e-6) {
        fail(sprintf("eigenvalues not in decreasing order: %.6f then %.6f",
                     $evals[$i - 1], $evals[$i]));
    }
}
if ($evals[0] <= 0.0 || $evals[1] <= 0.0) {
    fail(sprintf("top eigenvalues must be positive: %.6f %.6f",
                 $evals[0], $evals[1]));
}
if (!($evals[0] > $evals[1] + 1.0e-4)) {
    fail(sprintf("top eigenvalues are degenerate: %.6f %.6f",
                 $evals[0], $evals[1]));
}

open my $ef, '<', $evec_file
    or fail("cannot open evec file: $!");
my @lines;
while (my $line = <$ef>) {
    chomp $line;
    next if $line =~ /^\s*$/;
    push @lines, $line;
}
close $ef;
fail("evec expected header plus 5 sample rows, got " . scalar(@lines) . " lines")
    unless @lines == 6;

my $header = shift @lines;
if ($header !~ /^\s*#eigvals:\s*(.*?)\s*$/) {
    fail("evec header lacks #eigvals: <$header>");
}
my @hvals = split /\s+/, $1;
fail("evec header expected 2 eigenvalues, got " . scalar(@hvals))
    unless @hvals == 2;
for my $j (0 .. 1) {
    if ($hvals[$j] !~ /^-?\d+\.\d+$/) {
        fail("evec header eigenvalue is not numeric: <$hvals[$j]>");
    }
    if (abs($hvals[$j] - $evals[$j]) > 0.0011) {
        fail(sprintf("evec header eigenvalue %d (%.3f) does not match eval (%.6f)",
                     $j + 1, $hvals[$j], $evals[$j]));
    }
}

my @expected_ids = qw(SAMPLE0 SAMPLE1 SAMPLE2 SAMPLE3 SAMPLE4);
my @expected_groups = qw(Case Case Control Control Control);
my @pc = ([], []);
for my $i (0 .. 4) {
    my $line = shift @lines;
    my @t = split ' ', $line;
    if (@t != 4) {
        fail("evec sample row expected ID, two numeric PCs and group: <$line>");
    }
    if ($t[0] ne $expected_ids[$i]) {
        fail("evec sample ID mismatch: expected <$expected_ids[$i]> got <$t[0]>");
    }
    for my $j (1 .. 2) {
        if ($t[$j] !~ /^-?\d+\.\d+$/) {
            fail("evec PC value is not numeric in <$line>");
        }
        push @{$pc[$j - 1]}, 0.0 + $t[$j];
    }
    if ($t[3] ne $expected_groups[$i]) {
        fail("evec group mismatch for $t[0]: expected <$expected_groups[$i]> got <$t[3]>");
    }
}
for my $j (0 .. 1) {
    my @v = @{$pc[$j]};
    my $nonzero = grep { abs($_) > 1.0e-6 } @v;
    if ($nonzero == 0) {
        fail("PC " . ($j + 1) . " coordinates are all zero");
    }
    my ($min, $max) = ($v[0], $v[0]);
    for my $x (@v) {
        $min = $x if $x < $min;
        $max = $x if $x > $max;
    }
    if ($max - $min <= 1.0e-4) {
        fail("PC " . ($j + 1) . " coordinates are degenerate/constant");
    }
}
    1;
PERL
    then
        return 1
    fi

    printf 'PASS: smartpca computed 2 eigenvectors and 5 eigenvalues for 5 samples\n'
}

main() {
    local failures=0

    WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/eigensoft-test.XXXXXX")"

    if ! test_convertf_ped_to_eigenstrat; then
        failures=$((failures + 1))
    fi
    if ! test_smartpca_on_converted_data; then
        failures=$((failures + 1))
    fi

    if (( failures > 0 )); then
        printf 'TESTS_FAILED: %s failure(s)\n' "${failures}" >&2
        return 1
    fi

    printf 'ALL_TESTS_PASSED\n'
}

main "$@"
