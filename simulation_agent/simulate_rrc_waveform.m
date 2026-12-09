function result = simulate_rrc_waveform(symbols, symbolRate, alpha, sps, span)
% Toolbox-free RRC shaping and Welch PSD, using a centered frequency axis.
validateattributes(symbolRate, {'numeric'}, {'scalar','positive','real','finite'});
validateattributes(alpha, {'numeric'}, {'scalar','real','finite','>=',0,'<=',1});
validateattributes(sps, {'numeric'}, {'scalar','integer','>=',2});
validateattributes(span, {'numeric'}, {'scalar','integer','positive'});
if mod(span*sps,2) ~= 0
    error('Simulation:FilterLength','span * samplesPerSymbol must be even.');
end
symbols = symbols(:);
if numel(symbols) < 2*span+16
    error('Simulation:TooFewSymbols','Need more symbols to remove transients and estimate PSD.');
end
x = (-span*sps/2:span*sps/2).'/sps;
h = zeros(size(x));
tol = 1e-9;
for k = 1:numel(x)
    t = x(k);
    if alpha == 0
        h(k) = local_sinc(t);
    elseif abs(t) < tol
        h(k) = 1-alpha+4*alpha/pi;
    elseif abs(abs(t)-1/(4*alpha)) < tol
        h(k) = (alpha/sqrt(2))*((1+2/pi)*sin(pi/(4*alpha)) + ...
            (1-2/pi)*cos(pi/(4*alpha)));
    else
        h(k) = (sin(pi*t*(1-alpha)) + 4*alpha*t*cos(pi*t*(1+alpha))) / ...
            (pi*t*(1-(4*alpha*t)^2));
    end
end
h = h/sqrt(sum(abs(h).^2));
upsampled = zeros(numel(symbols)*sps,1);
upsampled(1:sps:end) = symbols;
fullWaveform = conv(upsampled,h,'full');
groupDelay = (numel(h)-1)/2;
waveform = fullWaveform(groupDelay+1:groupDelay+numel(upsampled));
Fs = symbolRate*sps;
validStart = span*sps+1;
validEnd = numel(waveform)-span*sps;
analysisIndices = (validStart:validEnd).';
segmentLength = min(4096,numel(analysisIndices));
segmentLength = 2^floor(log2(segmentLength));
if segmentLength < 256
    error('Simulation:TooFewSamples','Insufficient valid samples for spectrum analysis.');
end
overlap = floor(segmentLength/2);
hop = segmentLength-overlap;
nfft = 2^nextpow2(max(4096,2*segmentLength));
window = 0.5-0.5*cos(2*pi*(0:segmentLength-1)'/(segmentLength-1));
windowEnergy = sum(window.^2);
validWaveform = waveform(analysisIndices);
psdSum = zeros(nfft,1);
windowsUsed = 0;
for start = 1:hop:(numel(validWaveform)-segmentLength+1)
    segment = validWaveform(start:start+segmentLength-1);
    transformed = fft(segment.*window,nfft);
    psdSum = psdSum + abs(transformed).^2/(Fs*windowEnergy);
    windowsUsed = windowsUsed+1;
end
if windowsUsed == 0
    error('Simulation:PSD','No valid PSD analysis windows.');
end
psd = fftshift(psdSum/windowsUsed);
frequencyHz = (-nfft/2:nfft/2-1)'*Fs/nfft;
% 99 percent of total spectrum power within symmetric [-B,B].
df = Fs/nfft;
totalPower = sum(psd)*df;
if ~(totalPower > 0)
    error('Simulation:PSD','The PSD has no measurable power.');
end
[absFrequency,order] = sort(abs(frequencyHz));
cumulativePower = cumsum(psd(order))*df;
cutoffIdx = find(cumulativePower>=0.99*totalPower,1,'first');
estimate = absFrequency(cutoffIdx);
result = struct();
result.samples_per_symbol = sps;
result.sample_rate_Hz = Fs;
result.rrc_span_symbols = span;
result.rrc_taps = h;
result.filter_delay_samples = groupDelay;
result.waveform = waveform;
result.analysis_sample_indices = analysisIndices;
result.frequency_Hz = frequencyHz;
result.psd = psd;
result.bandwidth_estimate_Hz = estimate;
result.bandwidth_metric = ['Symmetric one-sided baseband half-width around DC containing ' ...
    '99% of Welch-estimated total two-sided signal power; not ideal band edge'];
result.psd_method = 'Welch, two-sided, fftshift, Hann window';
result.psd_settings = struct('segment_length',segmentLength, 'overlap',overlap, ...
    'fft_length',nfft,'windows_used',windowsUsed,'power_fraction',0.99, ...
    'frequency_resolution_Hz',df, 'window','Hann periodicity: symmetric');
end
function y = local_sinc(x)
if abs(x) < 1e-12
    y = 1;
else
    y = sin(pi*x)/(pi*x);
end
end
