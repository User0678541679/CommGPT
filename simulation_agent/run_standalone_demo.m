function run_standalone_demo()
% Demonstrate Member 2 independently with design-interface fixtures.
root = fileparts(mfilename('fullpath'));
for names = {'4-PAM','QPSK'}
    modulation = names{1};
    design = make_sample_design(modulation);
    result = run_simulation_agent(design,root);
    fprintf('%s: %s\n',modulation,result.status);
    if ~strcmp(result.status,'COMPLETE')
        error('Demo:SimulationFailed','%s: %s',modulation,strjoin(result.messages,' | '));
    end
    fprintf('  Mean constellation energy: %.6g\n',mean(result.symbol_energies));
    fprintf('  Minimum Euclidean distance: %.6g\n',result.dmin);
    fprintf('  99%% occupied-power half-width: %.6g Hz\n',result.bandwidth_estimate_Hz);
    fprintf('  Theoretical one-sided RRC band edge: %.6g Hz\n',design.predicted_bandwidth_Hz);
    fprintf('  Evidence: %s\n',result.output_folder);
end
end
