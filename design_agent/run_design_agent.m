function design = run_design_agent(request)
% Deterministic v1.0 handoff for a combined sampling and link request.
design = struct('interface_version','1.0','case_id',[],'status','FAIL', ...
    'inputs',{{}},'modulation',[],'M',[],'bits_per_sample',[], ...
    'bit_rate_bps',[],'bits_per_symbol',[],'symbol_rate_baud',[], ...
    'alpha',[],'minimum_bandwidth_Hz',[],'predicted_bandwidth_Hz',[], ...
    'available_bandwidth_Hz',[],'nyquist_pass',[],'bandwidth_pass',[], ...
    'bandwidth_convention','One-sided baseband: Bmin=Rs/2; Brc=(1+alpha)*Rs/2.', ...
    'assumptions',{{'PCM rate assumes fixed-length samples with no framing overhead.', ...
        'Nyquist equality is the ideal sampling boundary.', ...
        'Predicted bandwidth is the ideal RC/RRC band edge.'}}, ...
    'missing_inputs',{{}},'messages',{{}});
design.inputs = request;
if ~isstruct(request) || ~isscalar(request)
    design.messages = {'Request must be a scalar struct.'};
    return
end
if isfield(request,'case_id') && isTextLabel(request.case_id)
    design.case_id = char(request.case_id);
end
if ~isfield(request,'interface_version') || ...
        ~isTextLabel(request.interface_version) || ...
        ~strcmp(request.interface_version,'1.0') || isempty(design.case_id)
    design.messages = {'Request must supply interface_version 1.0 and a nonempty text case_id.'};
    return
end
required = {'fmax_Hz','fs_Hz','bits_per_sample','modulation','alpha','available_bandwidth_Hz'};
for k = 1:numel(required)
    name = required{k};
    if ~isfield(request,name) || isempty(request.(name)) || ...
            (isstring(request.(name)) && isscalar(request.(name)) && ...
            (ismissing(request.(name)) || strlength(request.(name)) == 0))
        design.missing_inputs{end+1} = name;
    end
end
if ~isempty(design.missing_inputs)
    design.status = 'NEEDS_INFORMATION';
    design.messages = {['Supply: ' strjoin(design.missing_inputs, ', ')]};
    return
end
try
    pcm = analyze_sampling_pcm(request.fmax_Hz,request.fs_Hz,request.bits_per_sample);
    design.bits_per_sample = pcm.bits_per_sample;
    design.bit_rate_bps = pcm.bit_rate_bps;
    design.nyquist_pass = pcm.nyquist_pass;
    if ~pcm.nyquist_pass
        design.messages = {sprintf('Nyquist violation: sampling rate is below %.17g Hz.', ...
            pcm.minimum_fs_Hz)};
        return
    end
    link = design_digital_link(pcm.bit_rate_bps,request.modulation,request.alpha, ...
        request.available_bandwidth_Hz);
    fields = {'modulation','M','bits_per_symbol','symbol_rate_baud','alpha', ...
        'minimum_bandwidth_Hz','predicted_bandwidth_Hz','available_bandwidth_Hz','bandwidth_pass'};
    for k = 1:numel(fields)
        design.(fields{k}) = link.(fields{k});
    end
    if link.bandwidth_pass
        design.status = 'READY';
    else
        design.messages = {'Predicted one-sided bandwidth exceeds the available bandwidth.'};
    end
catch problem
    design.messages = {getReport(problem,'extended','hyperlinks','off')};
end
end

function valid = isTextLabel(value)
valid = (ischar(value) && isrow(value) && ~isempty(value)) || ...
    (isstring(value) && isscalar(value) && ~ismissing(value) && strlength(value) > 0);
end
