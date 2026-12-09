function result = run_full_commgpt(request, projectRoot, opts)
% Executed three-stage MATLAB chain. Codex must route natural-language input here.
if nargin<2 || isempty(projectRoot), projectRoot=fileparts(mfilename('fullpath')); end
if nargin<3, opts=struct(); end
addpath(fullfile(projectRoot,'design_agent'),fullfile(projectRoot,'simulation_agent'), ...
    fullfile(projectRoot,'verification_agent'));
if ~isstruct(request) || ~isscalar(request) || ~isfield(request,'case_id') || ...
        ~(ischar(request.case_id) || (isstring(request.case_id) && isscalar(request.case_id)))
    error('CommGPT:BadRequest','Request must be a scalar struct with case_id.');
end
caseId=char(request.case_id);
if isempty(regexp(caseId,'^[A-Za-z0-9_-]+$','once'))
    error('CommGPT:UnsafeCaseID','Use only letters, numbers, dash and underscore.');
end
base=fullfile(projectRoot,'runs',caseId);
if ~exist(base,'dir'), mkdir(base); end
% Preserve repeated executions in separate attempts.
if exist(fullfile(base,'verification.mat'),'file') || exist(fullfile(base,'design.mat'),'file')
    k=2;
    while exist(fullfile(base,sprintf('attempt_%03d',k)),'dir'), k=k+1; end
    root=fullfile(base,sprintf('attempt_%03d',k)); mkdir(root);
else
    root=base;
end
% Simulation writes under projectRoot/runs/case_id itself. Never overwrite previous evidence.
design=run_design_agent(request);
simulation=run_simulation_agent(design,projectRoot);
verification=run_verification_agent(design,simulation);
initial=verification;
if isfield(opts,'inject_bad_bandwidth') && isequal(opts.inject_bad_bandwidth,true) && ...
        strcmp(simulation.status,'COMPLETE')
    % Explicitly labeled deliberate fault, only for the required correction test.
    bad=simulation;
    bad.bandwidth_estimate_Hz=simulation.bandwidth_estimate_Hz + ...
        max(design.predicted_bandwidth_Hz,10000);
    verification=run_verification_agent(design,bad);
    fault=struct('description','Deliberate reported-bandwidth corruption for T11', ...
        'original_bandwidth_Hz',simulation.bandwidth_estimate_Hz, ...
        'injected_bandwidth_Hz',bad.bandwidth_estimate_Hz, ...
        'failed_verification',verification);
    save(fullfile(root,'fault_injection.mat'),'fault','bad');
    if strcmp(verification.status,'FAIL')
        % Only the affected Simulation stage is re-executed from the same design.
        simulation=run_simulation_agent(design,projectRoot);
        verification=run_verification_agent(design,simulation);
    end
end
save(fullfile(root,'request.mat'),'request');
save(fullfile(root,'design.mat'),'design');
save(fullfile(root,'simulation.mat'),'simulation','-v7.3');
save(fullfile(root,'verification.mat'),'verification');
% Copy simulation evidence path rather than silently rewriting source plots.
execution=struct('interface_version','1.0','case_id',caseId, ...
    'tools',{{'run_design_agent','run_simulation_agent','run_verification_agent', ...
    'verify_design_constraints','verify_spectrum_evidence'}}, ...
    'design_status',design.status,'simulation_status',simulation.status, ...
    'verification_status',verification.status,'simulation_folder','', ...
    'fault_injection',isfield(opts,'inject_bad_bandwidth') && isequal(opts.inject_bad_bandwidth,true));
if isfield(simulation,'output_folder'),execution.simulation_folder=simulation.output_folder;end
save(fullfile(root,'integration_execution.mat'),'execution');
result=struct('request',request,'design',design,'simulation',simulation, ...
    'verification',verification,'execution',execution,'output_folder',root);
end
