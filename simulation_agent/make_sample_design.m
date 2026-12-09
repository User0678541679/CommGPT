function design = make_sample_design(modulation, caseId)
% Standalone interface-v1.0 fixture, NOT a substitute for the Design Agent.
if nargin < 1 || isempty(modulation)
    modulation = '4-PAM';
end
if nargin < 2 || isempty(caseId)
    caseId = ['standalone_' strrep(upper(char(modulation)),'-','')];
end
modulation = upper(char(modulation));
if ~ismember(modulation, {'4-PAM','QPSK'})
    error('Fixture:UnsupportedModulation','Use 4-PAM or QPSK.');
end
request = struct();
request.interface_version = '1.0';
request.case_id = char(caseId);
request.fmax_Hz = 4000;
request.fs_Hz = 12000;
request.bits_per_sample = 8;
request.modulation = modulation;
request.alpha = 0.25;
request.available_bandwidth_Hz = 32000;
design = struct();
design.interface_version = '1.0';
design.case_id = request.case_id;
design.status = 'READY';
design.inputs = request;
design.modulation = modulation;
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
design.assumptions = {'Standalone known-answer fixture; replace with Design Agent output for integration.'};
design.missing_inputs = {};
design.messages = {};
design.simulation_settings = struct('number_of_symbols',10000, ...
    'random_seed',3514,'samples_per_symbol',8,'rrc_span_symbols',10);
end
