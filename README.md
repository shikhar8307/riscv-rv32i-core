# RV32I Core with Hardware Loop Extension

A [single-cycle / pipelined] RV32I core in SystemVerilog with a custom
hardware-loop extension for zero-overhead looping.

## Features
- RV32I base integer ISA ([list exactly which instructions you support])
- Hardware loop extension: [explain lpstart/lpend/lpcount or your registers
  in 2-3 sentences — this is your unique twist, interviewers WILL ask]
- [memory interface? interrupt? be honest about scope]

## Architecture
[One paragraph: fetch → decode → execute → writeback as YOU built it.
An ASCII block diagram beats a wall of text.]

## Repository structure
    rtl/        core source
    tb/         testbench
    tests/      test programs (.hex)
    Makefile    one-command simulation

## How to simulate
    make sim        # compile + run + print PASS/FAIL
    make wave       # open GTKWave

## Verification
- [N] directed tests covering [arithmetic, branches, loops...]
- Testbench is self-checking: compares register file against expected
  values and prints PASS/FAIL (no waveform-eyeballing needed)

## License
MIT