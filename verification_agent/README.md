# Verification Agent
- Owned tool 1: `verify_design_constraints(design)` (independent source/rate checks)
- Owned tool 2: `verify_spectrum_evidence(design,simulation)` (independent FFT, geometry and filter checks)
- Wrapper: `verification = run_verification_agent(design, simulation)`
- `test_verification_agent` tests normal, changed, missing, corrupted and invalid evidence.

Requires MATLAB with standard core functions. The simulation agent implements its
own RRC and Welch PSD; verification deliberately uses a different whole-record
windowed FFT. Both label bandwidth as one-sided 99% occupied-power half-width.
The two estimates are permitted to differ by max(15% of theoretical RRC edge,
8 independent FFT bins), and both are checked for plausibility relative to the
ideal edge with a 10% edge tolerance. This is an engineering acceptance rule,
not a theorem, and should be revisited with the team after MATLAB measurements.
