# CommGPT — MATLAB Digital Communication Design and Verification

**AI-assisted team engineering project | MATLAB | 4-PAM / QPSK | PCM | Root-raised-cosine filtering**

CommGPT is a MATLAB workflow that evaluates a proposed digital communications link, generates a baseband simulation when the design is acceptable, and independently checks engineering constraints. It uses structured interfaces between **Design**, **Simulation**, and **Verification** modules.

## Demonstrated result

**12/12 test scenarios passed the expected-outcome checks** in the supplied executed MATLAB evaluation. This includes **nine successful designs**, **two intentionally rejected invalid designs (T7, T8)**, and **one incomplete-input case correctly requesting more information (T9)**.

- **T7:** sampling below the Nyquist requirement → design rejected.
- **T8:** deliberately altered bandwidth estimate → independent verification rejected it.
- **T9:** missing sampling-rate input → `NEEDS_INFORMATION`.
- **T11:** deliberate fault injection → verifier detects the fault; correction workflow succeeds.

See [`evidence/VALIDATION_INDEX.csv`](evidence/VALIDATION_INDEX.csv) and the [original executed MATLAB HTML report](evidence/original_matlab_reports/FINAL_TEST_RESULTS.html).

## Example link calculation

For a 4 kHz source sampled at 12 kHz with 8-bit PCM, the source rate is **96 kbit/s**. For 4-PAM or QPSK (2 bits/symbol), the symbol rate is **48 kbaud**. With RRC roll-off 0.25, the ideal one-sided baseband edge is **30 kHz**, below the example 32 kHz available bandwidth. The simulated 99%-power bandwidth is a different metric.

## Repository guide

| Location | Contents |
| --- | --- |
| `design_agent/` | Sampling, PCM and link design calculations |
| `simulation_agent/` | 4-PAM/QPSK mapping, RRC waveforms, PSD, PNG plots |
| `verification_agent/` | Independent design and simulation checks |
| `run_full_commgpt.m` | Integrated structured workflow |
| `run_submission_checks.m` | Runs and checks the 12 evaluation cases |
| `test_all_12_cases.m` | Defines the T1–T12 test scenarios |
| `evidence/validated_runs/` | Selected executed MATLAB records and associated plots |
| `evidence/original_matlab_reports/` | Original generated 12/12 CSV and HTML reports, unchanged |
| `docs/` | Team report and architecture illustration |

## Run in MATLAB

From the repository root:

```matlab
results = run_submission_checks;
```

This **executes the test suite again** and creates new files under `runs/`. Each new execution is separate from the archived evidence under `evidence/validated_runs/`. To avoid confusing archived results with new results, do not move files from `evidence/` into `runs/`.

You can also run a single workflow:

```matlab
request = struct('interface_version','1.0','case_id','MY_RUN', ...
    'fmax_Hz',4000,'fs_Hz',12000,'bits_per_sample',8, ...
    'modulation','4-PAM','alpha',0.25, ...
    'available_bandwidth_Hz',32000);
result = run_full_commgpt(request,pwd);
disp(result.verification.status)
```

**Requirements:** MATLAB with support for `-v7.3` MAT files. The provided simulator uses a toolbox-free RRC/Welch implementation.

## Evidence and portability

The archived original CSV/HTML reports contain absolute Windows paths from the machine that ran MATLAB. They are preserved as historical records. Use `evidence/VALIDATION_INDEX.csv` for **relative repository paths** to the selected results.

The saved `.mat` structs may also contain original absolute plot paths; those paths are historical metadata and **are not portable**. The actual PNG files are provided beside each selected test under `simulation_outputs/`. A fresh MATLAB run generates its own current paths.

## Engineering scope and limitations

- The simulations are **baseband, deterministic and noise-free**; they do **not** establish BER versus SNR or physical-channel performance.
- The design's ideal RRC band edge and measured occupied-power bandwidth are not interchangeable.
- A passing test suite establishes the behavior of these **12 scenarios**, not exhaustive verification.
- This repository demonstrates MATLAB module orchestration; it **does not independently demonstrate autonomous LLM tool selection or live MCP routing**.
- This was an **AI-assisted team project**. The source includes team-level contributions; do not represent all code as individually authored.

## Attribution

The original team report is included in `docs/`. Role-specific documentation is retained with each module. Source and recorded MATLAB outputs are preserved without altering their engineering results.
