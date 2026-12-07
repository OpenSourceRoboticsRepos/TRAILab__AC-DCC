function c = split(s, delim)
% Octave shim for MATLAB split(): char/cellstr input, returns a column cell array.
if nargin < 2, delim = ' '; end
if iscell(s), s = s{1}; end
c = strsplit(s, delim)';
end
