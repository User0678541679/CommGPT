# Validation evidence

- `VALIDATION_INDEX.csv`: portable case-by-case directory index.
- `validated_runs/T1` ... `T12`: selected source MATLAB execution artifacts.
- `simulation_outputs/`: original PNGs and `simulation.mat` generated in the simulation attempt corresponding to the selected integration run.
- `original_matlab_reports/`: unchanged generated reports documenting 12/12 successful expected outcomes.

**Important:** the MATLAB `.mat` files and original reports embed absolute Windows paths. They have not been rewritten or falsified. These paths refer to the original execution machine, not the GitHub repository.

For T11, the fault-injection MAT file is preserved. For T7/T8, `FAIL` is the correct design outcome; T9 expects `NEEDS_INFORMATION`.
