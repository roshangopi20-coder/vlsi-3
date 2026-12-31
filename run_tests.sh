#!/usr/bin/env bash
# Compile and simulate, then record observed results. Run from anywhere.
set -u
cd "$(dirname "$0")/.."
command -v iverilog >/dev/null && command -v vvp >/dev/null || {
    echo "Icarus Verilog (iverilog, vvp) is not installed. No results written."; exit 2; }

mkdir -p outputs/evidence
rm -f outputs/evidence/*.log outputs/evidence/*.vcd outputs/simulation-comparison.csv sim.out
iverilog -V 2>&1 | head -n 1 > outputs/evidence/tool-version.log
if ! iverilog -g2012 -Wall -o sim.out rtl/controller.v tb/tb_controller.v > outputs/evidence/compile.log 2>&1; then
    cat outputs/evidence/compile.log; echo "Compile failed."; exit 1
fi

results=outputs/validation-results.csv
echo "test_id,test_case,expected,observed,pass_fail,evidence" > "$results"
failed=0

record() {  # id, name, expected line, line prefix, log file
    observed=$(grep "^$4" "outputs/evidence/$5" | tail -n 1 | tr -d '\r')
    if [ "$observed" = "$3" ]; then status=PASS; else status=FAIL; failed=1; fi
    echo "$1,$2,$3,${observed:-no output},$status,outputs/evidence/$5" >> "$results"
}

vvp sim.out +CSV=data/practice-data.csv \
    +OUT=outputs/simulation-comparison.csv +VCD=outputs/evidence/waveform.vcd > outputs/evidence/T01_normal.log 2>&1
vvp sim.out +CSV=tests/inputs/missing-input.csv > outputs/evidence/T02_missing.log 2>&1
vvp sim.out +CSV=tests/inputs/constraint-violation.csv > outputs/evidence/T03_constraint.log 2>&1

vvp sim.out +CSV=tests/inputs/wrong-expected.csv > outputs/evidence/T05_mismatch.log 2>&1

record T01 "Normal input" "NORMAL: PASS 16/16 rows and all 16 combinations" NORMAL: T01_normal.log
record T02 "Missing or empty input" "REJECTED: line 2: input_a is missing" REJECTED: T02_missing.log
record T03 "Constraint violation" "REJECTED: line 2: enable is not 0 or 1" REJECTED: T03_constraint.log
record T04 "Clock and reset timing" "TIMING: PASS" TIMING: T01_normal.log
record T05 "Wrong output is detected" "NORMAL: FAIL rows=16 errors=1 seen=ffff" NORMAL: T05_mismatch.log

cat "$results"
exit $failed
