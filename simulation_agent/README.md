# CommGPT Track A — Simulation & Analysis Agent

MATLAB function package for Member 2. Designed to accept the team's agreed MATLAB scalar `design` structure (interface v1.0). Includes **two owned engineering tools** and one wrapper:

- `simulate_symbol_mapper(design,nSymbols,seed)` — Gray-coded 4-PAM and QPSK mapping; constellation, energy and minimum Euclidean distance.
- `simulate_rrc_waveform(symbols,symbolRate,alpha,sps,span)` — toolbox-free RRC pulse shaping, transmit waveform, Welch PSD and 99% symmetric occupied-power half-width.
- `run_simulation_agent(design,projectRoot)` — role entry point, saves `runs/<case_id>/simulation.mat` and three PNG figures. Later attempts are saved separately as `runs/<case_id>/attempt_002/` etc.

## Running

1. Add this directory to the MATLAB path or navigate to it in MATLAB.
2. Run `test_simulation_agent` (two modulation tests and non-READY refusal).
3. For a real end-to-end run, call `simulation = run_simulation_agent(design);` with the actual Design Agent result.
4. Hand the returned `simulation` directly to `run_verification_agent(design,simulation)`; do not manually retype intermediate results.

## Track A

4-PAM primary, QPSK comparison, fmax=4000 Hz, fs=12000 Hz, 8 bits/sample, alpha=0.25 and 32000 Hz available baseband bandwidth. Design Agent computes the rates; this Simulation Agent consumes them. It does not inject default Track A values into incomplete design requests.

## Defaults (overridable using `design.simulation_settings`)

10,000 symbols, random seed 3514, 8 samples/symbol, RRC span 10 symbols, unit average constellation energy, MSB-first Gray bit labeling, and no channel noise. Provide `number_of_symbols`, `random_seed`, `samples_per_symbol`, and `rrc_span_symbols` fields inside `design.simulation_settings` if a different configuration is needed.

PSD: MATLAB-only Welch calculation with symmetric Hann window, 50% overlap, two-sided `fftshift` axis and units of power/Hz for normalized discrete baseband samples. `bandwidth_estimate_Hz` is the **symmetric half-width around DC containing 99% of estimated two-sided power**. It is *not* a direct measurement of the ideal raised-cosine hard frequency support. Verification must separately check the design's theoretical one-sided baseband bandwidth `(1+alpha)*Rs/2`, and agree on metric/tolerance before comparing. Finite RRC span and waveform windowing create spectral leakage.

## MATLAB requirements

This implementation uses core MATLAB (`fft`, `conv`, `rng`, `saveas`, graphics) and avoids Communications Toolbox / Signal Processing Toolbox dependencies. Matlab execution is **not available in this preparation environment**; tests must be run and screenshots saved from your installed MATLAB/MCP session. Inspect the MATLAB execution log for unexpected errors. No results in the report should be called 'MATLAB-verified' until these tests are actually executed.

## Coordinator integration

- Role instruction: accept a `READY` design struct through the callable MATLAB interface; execute the mapper then RRC generator; return a complete `simulation` struct; never invent computed numbers or run on a non-READY design.
- Allowed tools: the two Member 2 engineering tools and wrapper entry point.
- The team's Codex coordinator must automatically transfer structures between roles and save execution arguments, outputs and errors.
- `simulation.symbol_mapping`, `simulation.filter_delay_samples`, `simulation.analysis_sample_indices`, `simulation.psd_method` and `simulation.psd_settings` are included for independent verification.

## Standalone testing before the Design Agent exists

The two additional *test-only* files are:

- `make_sample_design.m` — produces a scalar `design` struct with exactly the shared interface-v1.0 field names. These are **analytical reference inputs for testing**, not executed Design-Agent results.
- `run_standalone_demo.m` — passes the fixture directly to the Simulation Agent for both 4-PAM and QPSK, saves evidence, and prints paths and executed MATLAB results.

In MATLAB, change to this directory and run:

```matlab
run_standalone_demo
test_simulation_agent
```

The generated figures and `simulation.mat` appear under `runs/standalone_4PAM/` and `runs/standalone_QPSK/`. Repeated executions preserve earlier results by creating attempt subfolders. `test_simulation_agent` additionally performs invariants and rejects a non-READY design. Screenshots of the actual MATLAB command window and generated figures serve as T4-T6 evidence **only after** the code has executed successfully in MATLAB.

**When Member 1 is ready**, replace `make_sample_design(...)` with `design = run_design_agent(request)` and pass the returned struct directly to `run_simulation_agent(design,projectRoot)`. Do not submit the mock fixture as evidence that the actual Design Agent executed.
