function test_integrated_handoff()
% Test actual design->simulation chaining; does not replace Member 3 verification.
root = fileparts(mfilename('fullpath'));
base = struct('interface_version','1.0','case_id','HANDOFF_4PAM', ...
    'fmax_Hz',4000,'fs_Hz',12000,'bits_per_sample',8, ...
    'modulation','4-PAM','alpha',0.25,'available_bandwidth_Hz',32000);
for k = 1:2
    req = base;
    if k == 2
        req.case_id = 'HANDOFF_QPSK'; req.modulation = 'QPSK';
    end
    result = run_design_simulation(req,root);
    d = result.design; s = result.simulation;
    assert(strcmp(d.status,'READY') && strcmp(s.status,'COMPLETE'));
    assert(isequaln(s.design_used,d),'Simulation must preserve exact design record.');
    assert(d.bit_rate_bps == 96000 && d.symbol_rate_baud == 48000);
    assert(d.predicted_bandwidth_Hz == 30000);
    assert(size(s.constellation,1) == 4 && size(s.constellation,2) == 2);
    assert(abs(mean(s.symbol_energies)-1) < 1e-12);
    assert(all(isfinite(s.psd)) && all(s.psd >= 0));
    assert(numel(s.psd) == numel(s.frequency_Hz));
    assert(abs(s.sample_rate_Hz - d.symbol_rate_baud*s.samples_per_symbol)<1e-8);
    assert(exist(fullfile(result.output_folder,'request.mat'),'file')==2);
    assert(exist(fullfile(result.output_folder,'design.mat'),'file')==2);
    assert(exist(fullfile(result.output_folder,'simulation.mat'),'file')==2);
    recorded = load(fullfile(result.output_folder,'simulation.mat'),'simulation');
    assert(isequaln(recorded.simulation.design_used,d));
    fprintf('%s integrated handoff: PASS (MATLAB execution)\n',req.modulation);
end
req = base; req.case_id = 'HANDOFF_BLOCK'; req.fs_Hz = 7000;
result = run_design_simulation(req,root);
assert(strcmp(result.design.status,'FAIL'));
assert(~strcmp(result.simulation.status,'COMPLETE'));
assert(isempty(result.simulation.waveform));
fprintf('Invalid design blocked before waveform generation: PASS\n');
end
