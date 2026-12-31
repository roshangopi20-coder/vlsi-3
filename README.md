# Digital Controller (Simulated): Testbench

VLSI Design Internship, Task 03: Simulate testbench. Fictional practice case with synthetic data.
Builds on the Task 01 specification and Task 02 module.
The testbench is `tb/tb_controller.v`.

## Module

`rtl/controller.v`: `Q(next) = ~reset & enable & input_a & input_b`, registered on the rising edge of `clk`.

| Port | Direction | Meaning |
|---|---|---|
| clk | input | Clock |
| reset | input | Synchronous, active-high; priority over enable |
| enable | input | When 0, q becomes 0 |
| input_a, input_b | input | Data bits |
| q | output | Matches `expected_output` in the data |

## Assumptions and decisions

- The data has no clock, so a rising-edge registered output is a design choice.
- Synchronous reset is a design choice. q is unknown until the first clock edge.
- `enable=0` clears q rather than holding it.
- One `always` block with non-blocking assignment, to keep it synthesizable.
- The testbench rejects missing or non-binary values instead of filling them in.

## What the testbench does

- Reads each CSV row, drives the module and compares q with `expected_output`.
- Checks that all 16 input combinations were applied.
- Checks that reset acts only at a rising edge.
- Writes `outputs/simulation-comparison.csv` and `outputs/evidence/waveform.vcd` (open in GTKWave).

## Run

Needs Icarus Verilog. On GitHub the `verify` workflow installs it and runs on every push.
Locally:

```
bash scripts/run_tests.sh
```

## Workflow: original to output

1. `data/`: supplied CSV files, unchanged.
2. `rtl/controller.v`: the design.
3. `tb/tb_controller.v`: drives each CSV row and compares q with `expected_output`.
4. `scripts/run_tests.sh`: runs the five tests and writes `outputs/`.

`tests/inputs/` holds two synthetic bad-input files for T02, T03 and T05.
T05 changes the T08 expected value to 0, so the testbench should report one mismatch;
its log showing FAIL is the correct result. T04 and T05 are added tests. Test IDs are separate from the data's `case_id` values.

## Validation status

**Not run yet.** `outputs/validation-results.csv` shows `NOT RUN` until the simulation is executed.
After a GitHub run, download the `validation-evidence` artifact and commit its contents to `outputs/`.

## Limitations

- No synthesis, timing analysis or hardware test has been done. "Synthesizable" rests on the coding style.
- Setup/hold violations and metastability are not modelled.
- The CSV reader is for simulation only and expects short, unquoted fields.
