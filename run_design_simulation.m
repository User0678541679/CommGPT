function result = run_design_simulation(request, projectRoot)
% Executes the actual Member 1 -> Member 2 tools, preserves matched evidence.
% Member 3 verification is intentionally NOT claimed here.
if nargin < 2 || isempty(projectRoot)
    projectRoot = fileparts(mfilename('fullpath'));
end
addpath(fullfile(projectRoot,'design_agent'),fullfile(projectRoot,'simulation_agent'));
if ~isstruct(request) || ~isscalar(request) || ~isfield(request,'case_id') || ...
        ~(ischar(request.case_id) || (isstring(request.case_id) && isscalar(request.case_id)))
    error('Integration:CaseID','A scalar request with a text case_id is required.');
end
caseId = char(request.case_id);
if isempty(regexp(caseId,'^[A-Za-z0-9_-]+$','once'))
    error('Integration:CaseID','case_id must contain only letters, digits, underscore or hyphen.');
end

% Do not manufacture intermediate values: all calculations execute in MATLAB.
design = run_design_agent(request);
simulation = run_simulation_agent(design,projectRoot);

% READY simulations save their own evidence and can produce attempt_### folders.
if isfield(simulation,'output_folder') && ~isempty(simulation.output_folder)
    outputFolder = simulation.output_folder;
else
    % For blocked designs, save status records without generating a waveform.
    baseDir = fullfile(projectRoot,'runs',caseId);
    if ~exist(baseDir,'dir'), mkdir(baseDir); end
    outputFolder = baseDir;
    if exist(fullfile(outputFolder,'request.mat'),'file') || ...
            exist(fullfile(outputFolder,'simulation.mat'),'file')
        attempt = 2;
        while exist(fullfile(baseDir,sprintf('attempt_%03d',attempt)),'dir')
            attempt = attempt + 1;
        end
        outputFolder = fullfile(baseDir,sprintf('attempt_%03d',attempt));
        mkdir(outputFolder);
    end
    save(fullfile(outputFolder,'simulation.mat'),'simulation','-v7.3');
end
save(fullfile(outputFolder,'request.mat'),'request');
save(fullfile(outputFolder,'design.mat'),'design');

execution = struct('interface_version','1.0','case_id',caseId, ...
    'design_tool','run_design_agent','simulation_tool','run_simulation_agent', ...
    'design_status',design.status,'simulation_status',simulation.status, ...
    'project_root',projectRoot,'output_folder',outputFolder, ...
    'notes','Executed MATLAB tool chain; verification agent not yet connected.');
save(fullfile(outputFolder,'integration_execution.mat'),'execution');
result = struct('request',request,'design',design,'simulation',simulation, ...
    'execution',execution,'output_folder',outputFolder);
end
