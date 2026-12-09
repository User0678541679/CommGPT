function out = verify_design_constraints(design)
% Independently recompute physics and data-rate constraints from original inputs.
out = struct('status','NEEDS_INFORMATION','checks',struct([]),'messages',{{}},'correction_requests',struct([]));
if ~isstruct(design) || ~isscalar(design) || ~isfield(design,'inputs') || ~isstruct(design.inputs)
    out.messages = {'Original request inputs are missing: cannot verify the design.'};
    return
end
r = design.inputs;
required = {'fmax_Hz','fs_Hz','bits_per_sample','modulation','alpha','available_bandwidth_Hz'};
missing = required(~isfield(r,required));
for i = 1:numel(required)
    f=required{i};
    if isfield(r,f) && isempty(r.(f)), missing{end+1}=f; end %#ok<AGROW>
end
if ~isempty(missing)
    out.messages = {['Required user inputs: ' strjoin(unique(missing,'stable'),', ')]};
    out.status = 'NEEDS_INFORMATION';
    return
end
out.status = 'FAIL';
try
    validateattributes(r.fmax_Hz,{'numeric'},{'scalar','real','finite','positive'});
    validateattributes(r.fs_Hz,{'numeric'},{'scalar','real','finite','positive'});
    validateattributes(r.bits_per_sample,{'numeric'},{'scalar','real','finite','integer','>=',1,'<=',1023});
    validateattributes(r.alpha,{'numeric'},{'scalar','real','finite','>=',0,'<=',1});
    validateattributes(r.available_bandwidth_Hz,{'numeric'},{'scalar','real','finite','positive'});
    if ~ischar(r.modulation) || ~any(strcmp(r.modulation,{'4-PAM','QPSK'}))
        error('Verification:UnsupportedModulation','Use 4-PAM or QPSK.');
    end
    M=4; k=2; rb=double(r.fs_Hz)*double(r.bits_per_sample);
    rs=rb/k; bmin=rs/2; bedge=(1+r.alpha)*bmin;
    if ~all(isfinite([rb rs bmin bedge]))
        error('Verification:Overflow','Derived rates or bandwidth are nonfinite.');
    end
    nyquist = r.fs_Hz >= 2*r.fmax_Hz;
    feasible = bedge <= r.available_bandwidth_Hz;
    chk=struct('name',{},'expected',{},'actual',{},'tolerance',{},'pass',{},'evidence',{});
    chk(end+1)=check('Nyquist from original request',true,nyquist,0,'fs >= 2*fmax');
    chk(end+1)=check('RRC bandwidth within limit',true,feasible,0,'(1+alpha)*Rs/2 <= available BW');
    chk(end+1)=check('Design status READY',true,isfield(design,'status') && strcmp(design.status,'READY'),0,'READY required for output release');
    nums={'M','bits_per_sample','bit_rate_bps','bits_per_symbol','symbol_rate_baud','alpha', ...
        'minimum_bandwidth_Hz','predicted_bandwidth_Hz','available_bandwidth_Hz'};
    expected=[M double(r.bits_per_sample) rb k rs r.alpha bmin bedge r.available_bandwidth_Hz];
    for i=1:numel(nums)
        f=nums{i}; a=[];
        if isfield(design,f), a=design.(f); end
        tol=max(1e-9,abs(expected(i))*1e-9);
        chk(end+1)=check(['Independent ' f],expected(i),a,tol,'Recomputed from design.inputs; no reliance on reported rates');
    end
    modActual=[];
    if isfield(design,'modulation'), modActual=design.modulation; end
    chk(end+1)=check('Modulation label',r.modulation,modActual,0,'Direct original-request comparison');
    if isfield(design,'nyquist_pass')
        chk(end+1)=check('Reported Nyquist flag',nyquist,design.nyquist_pass,0,'Computed independently');
    end
    if isfield(design,'bandwidth_pass')
        chk(end+1)=check('Reported bandwidth flag',feasible,design.bandwidth_pass,0,'Computed independently');
    end
    out.checks=chk;
    if all([chk.pass]), out.status='PASS'; out.messages={'Independent design constraints passed.'};
    else
        out.messages={'One or more design constraints failed; do not release final answer.'};
        out.correction_requests = correction('Design','Fix invalid user inputs or inconsistent calculated fields; rerun Design, Simulation and Verification.');
    end
catch ME
    out.messages={['Design verification failure (' ME.identifier '): ' ME.message]};
    out.correction_requests=correction('Design','Correct inputs or modulation; rerun downstream stages.');
end
end
function c=check(name,expected,actual,tolerance,evidence)
pass=false;
if isnumeric(expected) || islogical(expected)
    pass=isscalar(actual) && (isnumeric(actual) || islogical(actual)) && ...
        isreal(actual) && isfinite(double(actual)) && abs(double(actual)-double(expected))<=tolerance;
elseif ischar(expected)
    pass=ischar(actual) && strcmp(expected,actual);
end
c=struct('name',name,'expected',expected,'actual',actual, ...
    'tolerance',tolerance,'pass',logical(pass),'evidence',evidence);
end
function r=correction(target,action)
r=struct('target_agent',target,'issue','Invalid or inconsistent design evidence', 'requested_action',action);
end
