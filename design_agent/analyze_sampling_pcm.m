function out = analyze_sampling_pcm(fmax_Hz, fs_Hz, bits_per_sample)
% Rates and level count use double precision. 2^1023 is the largest
% finite double power of two. Rates must also remain finite.
validateattributes(fmax_Hz, {'numeric'}, {'scalar','real','finite','positive'});
validateattributes(fs_Hz, {'numeric'}, {'scalar','real','finite','positive'});
validateattributes(bits_per_sample, {'numeric'}, ...
    {'scalar','real','finite','integer','>=',1,'<=',1023});
minimum_fs_Hz = 2 * double(fmax_Hz);
bit_rate_bps = double(fs_Hz) * double(bits_per_sample);
if ~isfinite(minimum_fs_Hz) || ~isfinite(bit_rate_bps)
    error('CommGPT:InvalidSamplingRate', 'Derived sampling and PCM rates must be finite.');
end
out = struct('minimum_fs_Hz', minimum_fs_Hz, ...
    'nyquist_pass', double(fs_Hz) >= minimum_fs_Hz, ...
    'quantization_levels', 2^double(bits_per_sample), ...
    'bits_per_sample', double(bits_per_sample), 'bit_rate_bps', bit_rate_bps);
end
