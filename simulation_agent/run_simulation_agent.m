function simulation = run_simulation_agent(design, projectRoot)
% Entry point for the role. Reads the design struct; never retypes its rates.
if nargin < 2 || isempty(projectRoot)
    projectRoot = fileparts(mfilename('fullpath'));
end
simulation = struct();
simulation.interface_version = '1.0';
simulation.case_id = '';
simulation.status = 'NEEDS_INFORMATION';
simulation.design_used = design;
simulation.rng_seed = [];
simulation.bits = [];
simulation.symbols = [];
simulation.constellation = [];
simulation.symbol_energies = [];
simulation.dmin = [];
simulation.samples_per_symbol = [];
simulation.sample_rate_Hz = [];
simulation.rrc_span_symbols = [];
simulation.rrc_taps = [];
simulation.waveform = [];
simulation.frequency_Hz = [];
simulation.psd = [];
simulation.bandwidth_estimate_Hz = [];
simulation.bandwidth_metric = '';
simulation.plot_paths = struct();
simulation.assumptions = {};
simulation.messages = {};
simulation.symbol_mapping = struct();
simulation.filter_delay_samples = [];
simulation.analysis_sample_indices = [];
simulation.psd_method = '';
simulation.psd_settings = struct();
if ~isstruct(design) || ~isscalar(design)
    simulation.messages = {'Design input must be one scalar MATLAB structure.'};
    return;
end
if isfield(design,'case_id') && (ischar(design.case_id) || isstring(design.case_id))
    simulation.case_id = char(design.case_id);
end
if ~isfield(design,'status') || ~strcmp(char(design.status),'READY')
    simulation.messages = {'Design status is not READY: no waveform was generated.'};
    if isfield(design,'status') && strcmp(char(design.status),'FAIL')
        simulation.status = 'FAIL';
    end
    return;
end
required = {'case_id','modulation','M','symbol_rate_baud','alpha', ...
    'bit_rate_bps','bits_per_symbol','predicted_bandwidth_Hz'};
missing = required(~isfield(design,required));
if ~isempty(missing)
    simulation.messages = {['Missing design fields: ' strjoin(missing,', ')]};
    return;
end
try
    caseId = char(design.case_id);
    if isempty(regexp(caseId,'^[A-Za-z0-9_-]+$','once'))
        error('Simulation:InvalidCaseID','case_id must contain only letters, digits, underscore or hyphen.');
    end
    if ~isfield(design,'interface_version') || ~strcmp(char(design.interface_version),'1.0')
        error('Simulation:Interface','Design interface_version must be 1.0.');
    end
    validateattributes(design.symbol_rate_baud, {'numeric'}, {'scalar','positive','finite'});
    validateattributes(design.bit_rate_bps, {'numeric'}, {'scalar','positive','finite'});
    validateattributes(design.alpha, {'numeric'}, {'scalar','real','finite','>=',0,'<=',1});
    expectedBitsPerSymbol = log2(design.M);
    if ~isfinite(expectedBitsPerSymbol) || abs(expectedBitsPerSymbol-2)>1e-12 || ...
            abs(design.bits_per_symbol-expectedBitsPerSymbol)>1e-9
        error('Simulation:DesignMismatch','Track A 4-PAM and QPSK require M=4, 2 bits/symbol.');
    end
    if abs(design.bit_rate_bps/design.bits_per_symbol-design.symbol_rate_baud) > ...
            1e-8*design.symbol_rate_baud
        error('Simulation:DesignMismatch','bit_rate_bps and symbol_rate_baud disagree.');
    end
    nSymbols = 10000; rngSeed = 3514; sps = 8; span = 10;
    if isfield(design,'simulation_settings') && isstruct(design.simulation_settings)
        opts = design.simulation_settings;
        if isfield(opts,'number_of_symbols'), nSymbols = opts.number_of_symbols; end
        if isfield(opts,'random_seed'), rngSeed = opts.random_seed; end
        if isfield(opts,'samples_per_symbol'), sps = opts.samples_per_symbol; end
        if isfield(opts,'rrc_span_symbols'), span = opts.rrc_span_symbols; end
    end
    mapping = simulate_symbol_mapper(design,nSymbols,rngSeed);
    wave = simulate_rrc_waveform(mapping.symbols,design.symbol_rate_baud,design.alpha,sps,span);
    simulation.rng_seed = rngSeed;
    simulation.bits = mapping.bits;
    simulation.symbols = mapping.symbols;
    simulation.constellation = mapping.constellation;
    simulation.symbol_energies = mapping.symbol_energies;
    simulation.dmin = mapping.dmin;
    simulation.symbol_mapping = mapping.symbol_mapping;
    simulation.samples_per_symbol = wave.samples_per_symbol;
    simulation.sample_rate_Hz = wave.sample_rate_Hz;
    simulation.rrc_span_symbols = wave.rrc_span_symbols;
    simulation.rrc_taps = wave.rrc_taps;
    simulation.waveform = wave.waveform;
    simulation.frequency_Hz = wave.frequency_Hz;
    simulation.psd = wave.psd;
    simulation.bandwidth_estimate_Hz = wave.bandwidth_estimate_Hz;
    simulation.bandwidth_metric = wave.bandwidth_metric;
    simulation.filter_delay_samples = wave.filter_delay_samples;
    simulation.analysis_sample_indices = wave.analysis_sample_indices;
    simulation.psd_method = wave.psd_method;
    simulation.psd_settings = wave.psd_settings;
    simulation.assumptions = {'Gray mapping, MSB-first bits', ...
        'Unit average constellation energy', ...
        'No additive channel noise', ...
        'Finite-span RRC; filter startup/ending transients excluded from PSD', ...
        '99% occupied-power bandwidth differs from the ideal raised-cosine band edge'};
    outDir = fullfile(projectRoot,'runs',caseId);
    if ~exist(outDir,'dir'), mkdir(outDir); end
    % Existing evidence remains intact: subsequent runs use attempt directories.
    if exist(fullfile(outDir,'simulation.mat'),'file')
        idx = 2;
        while exist(fullfile(outDir,sprintf('attempt_%03d',idx)),'dir')
            idx = idx+1;
        end
        outDir = fullfile(outDir,sprintf('attempt_%03d',idx));
        mkdir(outDir);
    end
    p1 = fullfile(outDir,'constellation.png');
    p2 = fullfile(outDir,'rrc_waveform.png');
    p3 = fullfile(outDir,'spectrum_psd.png');
    f1 = figure('Visible','off','Color','w');
    if strcmpi(char(design.modulation),'4-PAM')
        plot(mapping.constellation(:,1), zeros(size(mapping.constellation,1),1), ...
            'bo','MarkerFaceColor','b','MarkerSize',7);
        ylim([-0.5 0.5]);
    else
        plot(mapping.constellation(:,1),mapping.constellation(:,2), ...
            'bo','MarkerFaceColor','b','MarkerSize',7);
        axis equal;
    end
    grid on; xlabel('In-phase (I)'); ylabel('Quadrature (Q)');
    title(sprintf('%s constellation, Es average = 1',char(design.modulation)));
    hold on;
    for k=1:size(mapping.constellation,1)
        text(mapping.constellation(k,1)+0.045,mapping.constellation(k,2)+0.05, ...
            mapping.symbol_mapping.bit_labels{k});
    end
    saveas(f1,p1); close(f1);
    f2 = figure('Visible','off','Color','w');
    nShow = min(16*sps,numel(wave.waveform));
    timeMs = (0:nShow-1)'/wave.sample_rate_Hz*1000;
    plot(timeMs,real(wave.waveform(1:nShow)),'b-'); hold on;
    if ~isreal(wave.waveform)
        plot(timeMs,imag(wave.waveform(1:nShow)),'r--');
        legend('I','Q','Location','best');
    end
    xlabel('Time (ms)'); ylabel('Baseband amplitude'); grid on;
    title(sprintf('%s RRC waveform, alpha=%.3g',char(design.modulation),design.alpha));
    saveas(f2,p2); close(f2);
    f3 = figure('Visible','off','Color','w');
    plot(wave.frequency_Hz/1000,10*log10(wave.psd+realmin),'b'); hold on;
    edge = design.predicted_bandwidth_Hz/1000;
    yl=ylim;
    plot([-edge -edge],yl,'r--',[edge edge],yl,'r--');
    xlabel('Frequency (kHz)'); ylabel('PSD (dB/Hz)'); grid on;
    title(sprintf('%s baseband PSD (two-sided)',char(design.modulation)));
    saveas(f3,p3); close(f3);
    simulation.plot_paths = struct('constellation',p1,'waveform',p2,'spectrum_psd',p3);
    simulation.output_folder = outDir;
    simulation.status = 'COMPLETE';
    simulation.messages = {'MATLAB constellation, RRC waveform and Welch PSD executed.', ...
        'Estimated occupied-power half-width is not equal by definition to theoretical RRC edge.'};
    save(fullfile(outDir,'simulation.mat'),'simulation','-v7.3');
catch ME
    simulation.status = 'FAIL';
    simulation.messages = {['Simulation error (' ME.identifier '): ' ME.message]};
    fprintf(2,'Simulation failed: %s\n',getReport(ME,'extended','hyperlinks','off'));
end
end
