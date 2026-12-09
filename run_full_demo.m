function results=run_full_demo()
root=fileparts(mfilename('fullpath'));
base=struct('interface_version','1.0','case_id','DEMO_PRIMARY', ...
    'fmax_Hz',4000,'fs_Hz',12000,'bits_per_sample',8, ...
    'modulation','4-PAM','alpha',0.25,'available_bandwidth_Hz',32000);
reqs={base,base,base,base};
reqs{2}.case_id='DEMO_COMPARISON';reqs{2}.modulation='QPSK';
reqs{3}.case_id='DEMO_NYQUIST_FAIL';reqs{3}.fs_Hz=7000;
reqs{4}.case_id='DEMO_CORRECTION';
results=cell(1,4);
for n=1:4
    opts=struct('inject_bad_bandwidth',n==4);
    results{n}=run_full_commgpt(reqs{n},root,opts);
    fprintf('%s => design=%s, simulation=%s, verification=%s\n',reqs{n}.case_id, ...
        results{n}.design.status,results{n}.simulation.status,results{n}.verification.status);
end
end
