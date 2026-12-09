function results = run_integrated_demo()
% Real Design Agent feeds Simulation Agent without manual re-entry.
root = fileparts(mfilename('fullpath'));
base = struct('interface_version','1.0','case_id','INT_4PAM', ...
    'fmax_Hz',4000,'fs_Hz',12000,'bits_per_sample',8, ...
    'modulation','4-PAM','alpha',0.25,'available_bandwidth_Hz',32000);
requests = cell(1,5);
requests{1} = base;
requests{2} = base; requests{2}.case_id = 'INT_QPSK'; requests{2}.modulation = 'QPSK';
requests{3} = base; requests{3}.case_id = 'INT_CHANGED';
requests{3}.fmax_Hz = 3000; requests{3}.fs_Hz = 10000;
requests{3}.bits_per_sample = 6; requests{3}.alpha = 0.4;
requests{3}.available_bandwidth_Hz = 24000;
requests{4} = base; requests{4}.case_id = 'INT_NYQUIST_FAIL';
requests{4}.fs_Hz = 7000;
requests{5} = base; requests{5}.case_id = 'INT_BW_FAIL';
requests{5}.available_bandwidth_Hz = 20000;
results = cell(size(requests));
for k = 1:numel(requests)
    results{k} = run_design_simulation(requests{k},root);
    d = results{k}.design; s = results{k}.simulation;
    fprintf('%s: design=%s, simulation=%s\n',d.case_id,d.status,s.status);
    if strcmp(s.status,'COMPLETE')
        fprintf('  Rb=%.12g bps, Rs=%.12g baud, predicted edge=%.12g Hz\n', ...
            d.bit_rate_bps,d.symbol_rate_baud,d.predicted_bandwidth_Hz);
        fprintf('  Es avg=%.12g; dmin=%.12g; PSD 99%% half-width=%.12g Hz\n', ...
            mean(s.symbol_energies),s.dmin,s.bandwidth_estimate_Hz);
    else
        fprintf('  Simulation correctly stopped; messages: %s\n',strjoin(s.messages,' | '));
    end
    fprintf('  Saved: %s\n',results{k}.output_folder);
end
end
