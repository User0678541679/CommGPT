# Six owned engineering tools (minimum requirement: 2 per member)
| Owner | MATLAB tool | Inputs | Outputs | Provenance |
|---|---|---|---|---|
| Design | `analyze_sampling_pcm` | `fmax_Hz,fs_Hz,bits_per_sample` | Nyquist, levels, PCM rate | Provided by Member 1 |
| Design | `design_digital_link` | `Rb,modulation,alpha,Bavailable` | M, Rs, Nyquist edge, raised-cosine edge, feasibility | Provided by Member 1 |
| Simulation | `simulate_symbol_mapper` | `design,nSymbols,seed` | Gray mapping, coordinates, symbols, energy, dmin | Provided by Member 2 |
| Simulation | `simulate_rrc_waveform` | `symbols,Rs,alpha,sps,span` | RRC taps, waveform, Welch PSD and occupied half-width | Provided by Member 2 |
| Verification | `verify_design_constraints` | `design` | Independent Nyquist, PCM, rates, bandwidth, error flags | New |
| Verification | `verify_spectrum_evidence` | `design,simulation` | Independent FFT bandwidth, geometry checks, diagnostics | New |

Entry wrappers: `run_design_agent`, `run_simulation_agent`, `run_verification_agent`.
Coordination: `run_full_commgpt` (MATLAB deterministic execution), Codex/MCP agent routing
must be independently demonstrated.
