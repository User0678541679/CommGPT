# CommGPT Final — Member 1 Design Agent

Set MATLAB's current folder to this package or put this package on the MATLAB path. Use MATLAB MCP for numerical execution. Base MATLAB supplies all dependencies. The package is self-contained and requires no homework files.

```matlab
request = struct('interface_version','1.0','case_id','A', ...
    'fmax_Hz',4000,'fs_Hz',12000,'bits_per_sample',8, ...
    'modulation','4-PAM','alpha',0.25,'available_bandwidth_Hz',32000);
design = run_design_agent(request);
```

Use case_id as a nonempty text label and supply every engineering field for a combined analysis. Frequencies and bandwidths are in Hz, PCM bit rate in bit/s, symbol rate in baud, and alpha is dimensionless. The supported modulation labels are 4-PAM and QPSK. Outputs and ownership are documented in [tool_registry.md](tool_registry.md).

The wrapper returns the version 1.0 design struct with the original request in inputs. READY indicates that the design checks succeeded. FAIL includes a diagnostic for invalid inputs, violated constraints, or execution errors. NEEDS_INFORMATION identifies missing or empty required engineering inputs. Unavailable values and checks are empty. On failed Nyquist the wrapper retains the computed PCM diagnostics supported by the schema and stops before the link tool. On a bandwidth failure it retains the computed link values. Simulation and Verification consume this structure directly. Independent verification is a separate step.

Invoke test_design_agent through MATLAB MCP with this package as project_path. The script writes request.mat and design.mat in runs/A through runs/G, prints actual and analytical-reference results and checks, and reloads the primary handoff. Re-running replaces those seven test artifacts. These implementation checks exercise the MATLAB entry point. Natural-language routing is demonstrated separately.
