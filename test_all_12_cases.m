function table_out=test_all_12_cases()
% Exactly the mandated case IDs T1..T12; test runs must be executed in MATLAB.
root=fileparts(mfilename('fullpath'));
addpath(fullfile(root,'design_agent'),fullfile(root,'simulation_agent'), ...
    fullfile(root,'verification_agent'));
base=struct('interface_version','1.0','case_id','T1','fmax_Hz',4000, ...
    'fs_Hz',12000,'bits_per_sample',8,'modulation','4-PAM','alpha',0.25, ...
    'available_bandwidth_Hz',32000);
rows=cell(12,6);
for n=1:12
    r=base;r.case_id=sprintf('T%d',n);opts=struct();
    switch n
        case 3
            r.fmax_Hz=3000;r.fs_Hz=10000;r.bits_per_sample=6;
            r.alpha=0.4;r.available_bandwidth_Hz=24000;
        case 6
            r.modulation='QPSK';
        case 7
            r.fs_Hz=7000;
        case 9
            r=rmfield(r,'fs_Hz');
        case 11
            opts.inject_bad_bandwidth=true;
        case 12
            r.fmax_Hz=3100;r.fs_Hz=11000;r.bits_per_sample=7;
            r.alpha=0.3;r.available_bandwidth_Hz=27000;
            r.modulation='QPSK';
    end
    if n==8
        d=run_design_agent(r);
        d.predicted_bandwidth_Hz=d.predicted_bandwidth_Hz+5000;
        v=run_verification_agent(d,struct());
        actual=v.status;
        expected='FAIL';
        evidence='Altered design theoretical bandwidth caught independently';
        folder=fullfile(root,'runs',r.case_id);
        if ~exist(folder,'dir'),mkdir(folder);end
        request=r;design=d;verification=v;
        save(fullfile(folder,'request.mat'),'request');
        save(fullfile(folder,'design.mat'),'design');
        save(fullfile(folder,'verification.mat'),'verification');
    else
        run=run_full_commgpt(r,root,opts);
        actual=run.verification.status;
        expected='PASS';
        if n==7,expected='FAIL';end
        if n==9,expected='NEEDS_INFORMATION';end
        evidence=run.output_folder;
        if n==11
            faultFile=fullfile(run.output_folder,'fault_injection.mat');
            if ~exist(faultFile,'file')
                actual='NO_CORRECTION_EVIDENCE';
            else
                fault=load(faultFile,'fault');
                if ~strcmp(fault.fault.failed_verification.status,'FAIL')
                    actual='FAULT_NOT_DETECTED';
                end
            end
        end
        if n==1
            good=abs(run.design.bit_rate_bps-96000)<1e-9 && run.design.nyquist_pass;
            if ~good,actual='BAD_REFERENCE';end
        elseif n==2
            good=abs(run.design.symbol_rate_baud-48000)<1e-9 && ...
                abs(run.design.predicted_bandwidth_Hz-30000)<1e-9;
            if ~good,actual='BAD_REFERENCE';end
        end
    end
    rows(n,:)={sprintf('T%d',n),expected,actual,strcmp(actual,expected), ...
        strjoin({'Design','Simulation','Verification'},' -> '),evidence};
    fprintf('T%d: expected %s, actual %s [%s]\n',n,expected,actual, ...
        ternary(strcmp(actual,expected),'PASS','FAIL'));
end
table_out=cell2table(rows,'VariableNames', ...
    {'CaseID','Expected','Actual','Pass','Agents','Evidence'});
out=fullfile(root,'runs','evaluation_T1_T12.csv');
writetable(table_out,out);
fprintf('Wrote %s\n',out);
end
function s=ternary(c,a,b)
if c,s=a;else,s=b;end
end
