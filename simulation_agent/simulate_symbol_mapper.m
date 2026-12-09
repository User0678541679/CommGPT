function mapping = simulate_symbol_mapper(design, nSymbols, seed)
% Deterministic, toolbox-free Gray mapping for the Track A modulation pair.
% All generated constellation points have unit average symbol energy.
if nargin < 2 || isempty(nSymbols), nSymbols = 10000; end
if nargin < 3 || isempty(seed), seed = 3514; end
validateattributes(nSymbols, {'numeric'}, {'scalar','integer','positive','finite'});
validateattributes(seed, {'numeric'}, {'scalar','integer','nonnegative','finite'});
if ~isstruct(design) || ~isscalar(design) || ~isfield(design,'modulation')
    error('Simulation:MissingInput','A scalar design with modulation is required.');
end
modulation = upper(char(design.modulation));
switch modulation
    case '4-PAM'
        if ~isfield(design,'M') || ~isequal(design.M,4)
            error('Simulation:InvalidM','4-PAM requires M = 4.');
        end
        labels = {'00';'01';'11';'10'};
        points = [-3;-1;1;3]/sqrt(5);
        coordinates = [points zeros(4,1)];
        binaryToPoint = [1 2 4 3]; % 00->-3; 01->-1; 10->+3; 11->+1
    case 'QPSK'
        if ~isfield(design,'M') || ~isequal(design.M,4)
            error('Simulation:InvalidM','QPSK requires M = 4.');
        end
        labels = {'00';'01';'11';'10'};
        a = 1/sqrt(2);
        coordinates = [a a;-a a;-a -a;a -a];
        points = coordinates(:,1) + 1i*coordinates(:,2);
        binaryToPoint = [1 2 4 3]; % 00->(+,+); 01->(-,+); 10->(+,-); 11->(-,-)
    otherwise
        error('Simulation:UnsupportedModulation','Supported modulation: 4-PAM or QPSK.');
end
oldRng = rng;
cleanupRng = onCleanup(@() rng(oldRng)); %#ok<NASGU>
rng(seed,'twister');
bits = randi([0,1],nSymbols,2);
binaryIndex = bits(:,1)*2 + bits(:,2) + 1;
pointIndex = binaryToPoint(binaryIndex(:));
symbols = points(pointIndex);
D = abs(points(:)-points(:).');
D(1:numel(points)+1:end) = Inf;
mapping = struct();
mapping.bits = bits;
mapping.symbols = symbols(:);
mapping.constellation = coordinates;
mapping.symbol_energies = abs(points(:)).^2;
mapping.transmitted_symbol_energies = abs(symbols(:)).^2;
mapping.dmin = min(D(:));
mapping.symbol_mapping = struct('bit_labels',{labels}, ...
    'coordinates',coordinates,'bit_order','MSB-first', ...
    'coding','Gray','binary_index_to_point_index',binaryToPoint);
mapping.rng_seed = seed;
mapping.modulation = modulation;
mapping.average_constellation_energy = mean(abs(points).^2);
end
