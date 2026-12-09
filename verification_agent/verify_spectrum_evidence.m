function out = verify_spectrum_evidence(design,simulation)
% Independently compute a windowed periodogram from executed waveform samples.
% This is intentionally NOT a copy of simulation.psd or its reported estimate.
out=struct('status','FAIL','checks',struct([]),'messages',{{}},'correction_requests',struct([]), ...
    'independent_bandwidth_Hz',[],'theoretical_edge_Hz',[],'frequency_resolution_Hz',[]);
if ~isstruct(simulation) || ~isscalar(simulation) || ~isfield(simulation,'status') || ...
        ~strcmp(simulation.status,'COMPLETE')
    out.messages={'No complete executed simulation waveform is available.'};
    return
end
try
    required={'waveform','analysis_sample_indices','sample_rate_Hz','bandwidth_estimate_Hz', ...
        'symbol_mapping','rrc_taps','rrc_span_symbols','samples_per_symbol', ...
        'constellation','symbol_energies','dmin'};
    for j=1:numel(required)
        if ~isfield(simulation,required{j}) || isempty(simulation.(required{j}))
            error('Verification:MissingEvidence',['Missing simulation evidence: ' required{j}]);
        end
    end
    signal=simulation.waveform(:); ix=simulation.analysis_sample_indices(:);
    if ~isnumeric(signal) || ~isvector(signal) || ~all(isfinite(signal)) || ...
            ~isnumeric(ix) || any(ix~=floor(ix)) || any(ix<1) || any(ix>numel(signal))
        error('Verification:BadWaveform','Invalid waveform or analysis indices.');
    end
    x=signal(ix);
    if numel(x)<1024, error('Verification:ShortWaveform','Not enough valid samples.'); end
    Fs=simulation.sample_rate_Hz;
    validateattributes(Fs,{'numeric'},{'scalar','real','finite','positive'});
    nfft=2^nextpow2(max(8192,numel(x))); % whole-record FFT, unlike simulation's Welch PSD
    w=0.5-0.5*cos(2*pi*(0:numel(x)-1)'/(numel(x)-1));
    x=x-mean(x);
    p=abs(fftshift(fft(x.*w,nfft))).^2/(Fs*sum(w.^2));
    f=(-nfft/2:nfft/2-1)'*Fs/nfft;
    df=Fs/nfft;
    [~,order]=sort(abs(f));
    c=cumsum(p(order))*df;
    if ~(c(end)>0), error('Verification:ZeroPSD','Zero independent spectral power.'); end
    idx=find(c>=0.99*c(end),1,'first');
    observed=abs(f(order(idx)));
    rb=double(design.inputs.fs_Hz)*double(design.inputs.bits_per_sample);
    rs=rb/2;
    theoretical=(1+double(design.inputs.alpha))*rs/2;
    binTol=2*df;
    % Different estimators (whole-record tapered periodogram vs overlapped Welch)
    % can differ; enforce a disclosed conservative absolute frequency tolerance.
    compareTol=max(0.15*theoretical,8*df);
    edgeTol=max(0.10*theoretical,8*df);
    expectedDmin=2/sqrt(5);
    if strcmp(design.inputs.modulation,'QPSK'), expectedDmin=sqrt(2); end
    chk=struct('name',{},'expected',{},'actual',{},'tolerance',{},'pass',{},'evidence',{});
    chk(end+1)=check('Independent vs reported 99% half-width',observed, ...
        simulation.bandwidth_estimate_Hz,compareTol,'Whole-record tapered FFT vs MATLAB Welch PSD');
    chk(end+1)=check('Independent half-width within predicted edge',true, ...
        observed<=theoretical+edgeTol,0,'Finite-window power containment is not ideal spectral support');
    chk(end+1)=check('Reported sample frequency equals samples/symbol times Rs', ...
        simulation.samples_per_symbol*rs,Fs,max(1e-8,Fs*1e-9),'Baseband sampling rate');
    chk(end+1)=check('Constellation average energy',1,mean(simulation.symbol_energies),1e-9, ...
        'Unit average symbol energy');
    chk(end+1)=check('Constellation minimum distance',expectedDmin, ...
        simulation.dmin,1e-8,'Independent ideal geometry, Es=1');
    chk(end+1)=check('RRC taps unit norm',1,sum(abs(simulation.rrc_taps).^2),1e-8, ...
        'Normalized finite-span filter taps');
    chk(end+1)=check('Simulation has one-sided metric label',true, ...
        isfield(simulation,'bandwidth_metric') && ...
        ~isempty(strfind(lower(simulation.bandwidth_metric),'half-width')),0, ...
        'Required explicit one-sided occupied-power convention');
    if isfield(simulation,'constellation')
        chk(end+1)=check('Four 2-column symbol coordinates',true, ...
            isequal(size(simulation.constellation),[4 2]),0,'Track A schemes both have four points');
    end
    out.checks=chk;
    out.independent_bandwidth_Hz=observed;
    out.theoretical_edge_Hz=theoretical;
    out.frequency_resolution_Hz=df;
    if all([chk.pass])
        out.status='PASS';
        out.messages={sprintf('Independent FFT 99%% half-width %.8g Hz; theoretical edge %.8g Hz.',observed,theoretical)};
    else
        out.messages={'Independent signal or spectral check failed.'};
        out.correction_requests=struct('target_agent','Simulation', ...
            'issue','Independent FFT or geometry mismatch', ...
            'requested_action','Regenerate simulation evidence; re-run independent verification.');
    end
catch ME
    out.messages={['Spectrum verification failure (' ME.identifier '): ' ME.message]};
    out.correction_requests=struct('target_agent','Simulation', ...
        'issue',ME.message,'requested_action','Re-run waveform/spectrum simulation with complete evidence.');
end
end
function c=check(name,expected,actual,tolerance,evidence)
if islogical(expected)
    pass=islogical(actual) && isscalar(actual) && actual==expected;
else
    pass=isnumeric(actual) && isscalar(actual) && isreal(actual) && isfinite(actual) && ...
        abs(actual-expected)<=tolerance;
end
c=struct('name',name,'expected',expected,'actual',actual, ...
    'tolerance',tolerance,'pass',logical(pass),'evidence',evidence);
end
