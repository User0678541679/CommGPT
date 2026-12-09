function test_simulation_agent()
% Tests T4/T5/T6-style behavior against analytical geometric/integrity invariants.
root = fileparts(mfilename('fullpath'));
for scheme = {'4-PAM','QPSK'}
    modName = scheme{1};
    design = struct();
    design.interface_version = '1.0';
    design.case_id = ['T456_' strrep(modName,'-','')];
    design.status = 'READY';
    design.inputs = struct('fmax_Hz',4000,'fs_Hz',12000,'bits_per_sample',8);
    design.modulation = modName;
    design.M = 4;
    design.bits_per_sample = 8;
    design.bit_rate_bps = 96000;
    design.bits_per_symbol = 2;
    design.symbol_rate_baud = 48000;
    design.alpha = 0.25;
    design.minimum_bandwidth_Hz = 24000;
    design.predicted_bandwidth_Hz = 30000;
    design.available_bandwidth_Hz = 32000;
    design.nyquist_pass = true;
    design.bandwidth_pass = true;
    design.bandwidth_convention = 'one-sided baseband';
    design.assumptions = {};
    design.missing_inputs = {};
    design.messages = {};
    result = run_simulation_agent(design,root);
    assert(strcmp(result.status,'COMPLETE'),strjoin(result.messages,' | '));
    assert(size(result.constellation,1)==4);
    assert(size(result.constellation,2)==2);
    assert(abs(mean(result.symbol_energies)-1)<1e-12);
    assert(result.sample_rate_Hz==result.samples_per_symbol*design.symbol_rate_baud);
    assert(numel(result.frequency_Hz)==numel(result.psd));
    assert(all(isfinite(result.psd)) && all(result.psd>=0));
    if strcmp(modName,'4-PAM')
        assert(abs(result.dmin-2/sqrt(5))<1e-12);
        assert(isreal(result.waveform));
    else
        assert(abs(result.dmin-sqrt(2))<1e-12);
        assert(~isreal(result.waveform));
    end
    fprintf('%s T4-T6: PASS. Estimate = %.3f Hz; output: %s\n', ...
        modName,result.bandwidth_estimate_Hz,result.output_folder);
end
invalid = struct('status','FAIL','case_id','blocked','interface_version','1.0');
blocked = run_simulation_agent(invalid,root);
assert(strcmp(blocked.status,'FAIL') && isempty(blocked.waveform));
fprintf('Non-READY design correctly blocked.\n');
end
