function results = run_submission_checks()
% Runs all required cases, checks underlying evidence, and generates a printable report.
root = fileparts(mfilename('fullpath'));
addpath(root,fullfile(root,'design_agent'),fullfile(root,'simulation_agent'),fullfile(root,'verification_agent'));
fprintf('\n===== COMMGPT FINAL VALIDATION (T1-T12) =====\n');
results = test_all_12_cases();
caseIDs = cellstr(results.CaseID);
for n=1:12
    id=caseIDs{n};
    folder=fullfile(root,'runs',id);
    % Use the actual execution folder returned by test_all_12_cases.
    % Repeated runs are archived under attempt_002, attempt_003, etc.
    % T8 uses the case root because it is a standalone negative test.
    if n~=8 && ~isempty(results.Evidence{n}) && isfolder(results.Evidence{n})
        folder=results.Evidence{n};
    end
    try
        if ~results.Pass(n), continue; end
        switch n
            case {1,2,3,4,5,6,10,11,12}
                assert(exist(fullfile(folder,'design.mat'),'file')==2,'Missing design.mat');
                assert(exist(fullfile(folder,'simulation.mat'),'file')==2,'Missing simulation.mat');
                assert(exist(fullfile(folder,'verification.mat'),'file')==2,'Missing verification.mat');
                D=load(fullfile(folder,'design.mat'),'design');d=D.design;
                S=load(fullfile(folder,'simulation.mat'),'simulation');s=S.simulation;
                V=load(fullfile(folder,'verification.mat'),'verification');v=V.verification;
                assert(strcmp(v.status,'PASS'),'Verifier not PASS');
                assert(strcmp(s.status,'COMPLETE'),'Simulation not COMPLETE');
                assert(numel(v.checks)>=3 && all([v.checks.pass]),'Failed independent verification check');
                assert(strcmp(d.interface_version,'1.0') && strcmp(s.interface_version,'1.0'),'Interface mismatch');
                assert(strcmp(s.design_used.case_id,d.case_id),'Incorrect design handoff');
                assert(numel(s.symbols)>100 && ~isempty(s.waveform),'Missing executed samples');
                assert(isequal(size(s.constellation),[4,2]),'Wrong constellation geometry');
                assert(abs(mean(s.symbol_energies)-1)<1e-9,'Energy normalization mismatch');
                assert(exist(s.plot_paths.constellation,'file')==2,'Missing constellation plot');
                assert(exist(s.plot_paths.waveform,'file')==2,'Missing waveform plot');
                assert(exist(s.plot_paths.spectrum_psd,'file')==2,'Missing PSD plot');
                assert(numel(s.psd)==numel(s.frequency_Hz),'PSD/axis mismatch');
                if n==1
                    assert(d.nyquist_pass && d.bit_rate_bps==96000,'T1 known-answer failed');
                elseif n==2
                    assert(d.symbol_rate_baud==48000 && d.predicted_bandwidth_Hz==30000,'T2 known-answer failed');
                elseif n==3 || n==12
                    assert(d.inputs.fs_Hz~=12000,'Changed parameters were not applied');
                elseif n==4
                    assert(strcmp(d.modulation,'4-PAM') && abs(s.dmin-2/sqrt(5))<1e-8,'T4 incorrect levels');
                elseif n==5
                    assert(~isempty(s.rrc_taps) && s.filter_delay_samples>0,'T5 incomplete RRC evidence');
                elseif n==6
                    assert(strcmp(d.modulation,'QPSK') && isreal(s.psd) && all(s.psd>=0),'T6 spectrum invalid');
                elseif n==11
                    ff=fullfile(folder,'fault_injection.mat');
                    assert(exist(ff,'file')==2,'No correction evidence');
                    F=load(ff,'fault');
                    assert(strcmp(F.fault.failed_verification.status,'FAIL'),'Injected failure was not caught');
                end
            case 7
                D=load(fullfile(folder,'design.mat'),'design');
                V=load(fullfile(folder,'verification.mat'),'verification');
                assert(strcmp(D.design.status,'FAIL') && strcmp(V.verification.status,'FAIL'),'Nyquist failure not rejected');
            case 8
                V=load(fullfile(folder,'verification.mat'),'verification');
                assert(strcmp(V.verification.status,'FAIL'),'Bad design not rejected');
            case 9
                D=load(fullfile(folder,'design.mat'),'design');
                V=load(fullfile(folder,'verification.mat'),'verification');
                assert(strcmp(D.design.status,'NEEDS_INFORMATION') && strcmp(V.verification.status,'NEEDS_INFORMATION'), 'Missing input not reported');
        end
    catch ME
        results.Pass(n)=false;
        results.Actual{n}=['EVIDENCE_FAIL: ' ME.message];
        fprintf(2,'%s FAILED independent evidence check: %s\n',id,ME.message);
    end
end
out=fullfile(root,'runs');
if ~exist(out,'dir'),mkdir(out);end
writetable(results,fullfile(out,'evaluation_T1_T12_VERIFIED.csv'));
write_html(results,fullfile(out,'FINAL_TEST_RESULTS.html'));
fprintf('\n===== RESULTS: %d/12 PASSED =====\n',sum(results.Pass));
for n=1:12
    fprintf('%s: %s - %s\n',caseIDs{n},password(results.Pass(n)),results.Actual{n});
end
fprintf('CSV : %s\n',fullfile(out,'evaluation_T1_T12_VERIFIED.csv'));
fprintf('HTML: %s\n',fullfile(out,'FINAL_TEST_RESULTS.html'));
if ~all(results.Pass)
    warning('CommGPT:NotAllPassed','NOT ALL 12 CASES PASSED. Do not report 12/12 PASS.');
end
end
function s=password(b)
if b,s='PASS';else,s='FAIL';end
end
function write_html(t,path)
f=fopen(path,'w');
if f<0,error('Cannot open output HTML');end
c=onCleanup(@()fclose(f)); %#ok<NASGU>
fprintf(f,'<!doctype html><html><head><meta charset="utf-8"><title>CommGPT Executed Evaluation</title><style>body{font:12px Arial;margin:32px}h1{color:#163d60}table{border-collapse:collapse;width:100%%}td,th{border:1px solid #999;padding:7px;text-align:left}th{background:#dcebf5}.ok{color:green;font-weight:bold}.no{color:#a00;font-weight:bold}</style></head><body>');
fprintf(f,'<h1>CommGPT Track A - Executed MATLAB Evaluation</h1><p>Generated by run_submission_checks.m from MATLAB executions and saved evidence. Passed %d of 12 cases.</p>',sum(t.Pass));
fprintf(f,'<table><tr><th>Case</th><th>Expected status</th><th>Actual status</th><th>Evidence check</th><th>Evidence</th></tr>');
for i=1:height(t)
    fprintf(f,'<tr><td>%s</td><td>%s</td><td>%s</td><td class="%s">%s</td><td>%s</td></tr>', ...
        html(t.CaseID{i}),html(t.Expected{i}),html(t.Actual{i}), ...
        tern(t.Pass(i),'ok','no'),password(t.Pass(i)),html(t.Evidence{i}));
end
fprintf(f,'</table><p>Note: FAIL is the expected safety outcome for T7 and T8; NEEDS_INFORMATION is expected for T9. A test passes only when the correct behavior and required evidence are demonstrated.</p></body></html>');
end
function v=tern(c,a,b)
if c,v=a;else,v=b;end
end
function s=html(x)
s=char(x);s=strrep(s,'&','&amp;');s=strrep(s,'<','&lt;');s=strrep(s,'>','&gt;');s=strrep(s,'"','&quot;');
end
