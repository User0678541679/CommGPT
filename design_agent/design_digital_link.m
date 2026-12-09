function out = design_digital_link(bit_rate_bps, modulation, alpha, available_bandwidth_Hz)
% The available bandwidth is an upper bound on the one-sided band edge.
validateattributes(bit_rate_bps, {'numeric'}, {'scalar','real','finite','positive'});
validateattributes(alpha, {'numeric'}, {'scalar','real','finite','>=',0,'<=',1});
validateattributes(available_bandwidth_Hz, {'numeric'}, ...
    {'scalar','real','finite','positive'});
if isstring(modulation) && isscalar(modulation) && ~ismissing(modulation)
    modulation = char(modulation);
end
if ~ischar(modulation) || ~isrow(modulation) || ...
        ~any(strcmp(modulation, {'4-PAM','QPSK'}))
    error('CommGPT:InvalidModulation', 'Modulation must be 4-PAM or QPSK.');
end
M = 4;
bits_per_symbol = log2(M);
symbol_rate_baud = double(bit_rate_bps) / bits_per_symbol;
minimum_bandwidth_Hz = symbol_rate_baud / 2;
if minimum_bandwidth_Hz <= 0
    error('CommGPT:InvalidLinkRate', 'Minimum bandwidth underflows double precision.');
end
predicted_bandwidth_Hz = (1 + double(alpha)) * minimum_bandwidth_Hz;
out = struct('modulation', modulation, 'M', M, ...
    'representation_dimension', 1 + double(strcmp(modulation, 'QPSK')), ...
    'bits_per_symbol', bits_per_symbol, 'symbol_rate_baud', symbol_rate_baud, ...
    'minimum_bandwidth_Hz', minimum_bandwidth_Hz, ...
    'predicted_bandwidth_Hz', predicted_bandwidth_Hz, ...
    'alpha', double(alpha), 'available_bandwidth_Hz', double(available_bandwidth_Hz), ...
    'bandwidth_pass', predicted_bandwidth_Hz <= double(available_bandwidth_Hz));
end
