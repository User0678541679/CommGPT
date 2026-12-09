function test_verification_agent()
root=fileparts(mfilename('fullpath'));
addpath(fullfile(root,'design_agent'),fullfile(root,'simulation_agent'), ...
    fullfile(root,'verification_agent'));
base=struct('interface_version','1.0','case_id','VERIFY_VALID','fmax_Hz',4000, ...
    'fs_Hz',12000,'bits_per_sample',8,'modulation','4-PAM','alpha',0.25, ...
    'available_bandwidth_Hz',32000);
d=run_design_agent(base);
s=run_simulation_agent(d,root);
v=run_verification_agent(d,s);
assert(strcmp(v.status,'PASS'),strjoin(v.messages,' | '));
fprintf('Valid design/waveform independent checks PASS (%d checks).\n',numel(v.checks));
bad=d;bad.predicted_bandwidth_Hz=bad.predicted_bandwidth_Hz+10000;
v=run_verification_agent(bad,s);
assert(strcmp(v.status,'FAIL'));
fprintf('Altered design bandwidth rejected.\n');
badS=s;badS.bandwidth_estimate_Hz=badS.bandwidth_estimate_Hz+30000;
v=run_verification_agent(d,badS);
assert(strcmp(v.status,'FAIL'));
fprintf('Altered simulation bandwidth rejected.\n');
missing=rmfield(base,'fs_Hz'); d2=run_design_agent(missing);
v=run_verification_agent(d2,struct());
assert(strcmp(v.status,'NEEDS_INFORMATION'));
fprintf('Missing input correctly reported.\n');
end
