# CommGPT Track A - Coordinating Agent Instructions

Three separate roles and engineering-tool ownership:
- Design: `analyze_sampling_pcm`, `design_digital_link`, wrapper `run_design_agent`
- Simulation: `simulate_symbol_mapper`, `simulate_rrc_waveform`, wrapper `run_simulation_agent`
- Verification: `verify_design_constraints`, `verify_spectrum_evidence`, wrapper `run_verification_agent`

A natural-language user request must be parsed into the interface-v1.0 `request` struct
without making up absent parameters; the agent selects the correct tools and executes
MATLAB via MCP. For the explicit Track A default mission only, use the provided assigned
parameters. The execution orchestration is `run_full_commgpt(request,projectRoot,opts)`.

No numerical result or plot may be described as MATLAB-executed until actual execution.
Pass structs directly. Return PASS, FAIL, NEEDS_INFORMATION, and evidence paths.
On FAIL from verification, route a structured correction request to Design or
Simulation, rerun affected stages, and reverify. Do not silently change user inputs.
The deliberately corrupted T11 exercise is only for testing recovery and must be
labeled as injected. Never pretend the independent verifier ran before it did.
