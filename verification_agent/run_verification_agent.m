function verification = run_verification_agent(design,simulation)
% Member 3 entry; must not call Design or Simulation calculation tools.
verification=struct('interface_version','1.0','case_id','','status','NEEDS_INFORMATION', ...
    'checks',struct([]),'messages',{{}},'correction_requests',struct([]));
if isstruct(design) && isscalar(design) && isfield(design,'case_id')
    verification.case_id=char(design.case_id);
end
c=verify_design_constraints(design);
verification.checks=c.checks;
verification.messages=c.messages;
verification.correction_requests=c.correction_requests;
if ~strcmp(c.status,'PASS')
    verification.status=c.status;
    return
end
s=verify_spectrum_evidence(design,simulation);
verification.checks=[verification.checks s.checks];
verification.messages=[verification.messages s.messages];
verification.correction_requests=[verification.correction_requests s.correction_requests];
verification.status=s.status;
end
