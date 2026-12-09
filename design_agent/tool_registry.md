# Member 1 tool registry

| Callable | Owner | Inputs | Outputs |
| --- | --- | --- | --- |
| analyze_sampling_pcm(fmax_Hz, fs_Hz, bits_per_sample) | Design Agent | Positive finite source and sampling frequencies in Hz, positive integer PCM depth | minimum_fs_Hz, nyquist_pass, quantization_levels, bits_per_sample, bit_rate_bps |
| design_digital_link(bit_rate_bps, modulation, alpha, available_bandwidth_Hz) | Design Agent | Positive finite bit/s, 4-PAM or QPSK, roll-off in [0,1], positive finite bandwidth budget in Hz | Canonical modulation, M, representation_dimension, bits_per_symbol, symbol_rate_baud, minimum_bandwidth_Hz, predicted_bandwidth_Hz, alpha, available_bandwidth_Hz, bandwidth_pass |
| run_design_agent(request) | Design Agent | Scalar version 1.0 request struct | Version 1.0 handoff struct with rates, predicted one-sided bandwidth, assumptions, status, check flags, original inputs, missing inputs, and diagnostics |

The sampling tool adapts the HW2 Nyquist inequality and PCM rate calculation from analyze_pcm_link. It accepts bits/sample directly and computes 2^bits_per_sample levels. Voltage and voltage-dependent quantities are outside its scope. Double precision supports depth 1 through 1023 for the level count. Derived sampling and bit rates must stay finite.

The link tool adapts the HW3 rate and one-sided bandwidth formulas from analyze_pam_rc_link. It supports both schemes with a four-symbol alphabet and returns the representation dimension in the tool result. It compares the RC/RRC band edge directly to the budget. It rejects rates whose minimum bandwidth rounds to zero. The handoff follows the agreed schema, which carries the modulation label and leaves representation dimension in the link tool output.

All three functions use base MATLAB. The wrapper is new. All source needed for execution is in this package.
