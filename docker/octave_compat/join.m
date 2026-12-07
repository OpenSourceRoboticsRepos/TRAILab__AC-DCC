function s = join(c, delim)
% Octave shim for MATLAB join() on a cell array of char (default delimiter: space).
if nargin < 2, delim = ' '; end
if ischar(c), s = c; return; end
s = strjoin(c(:)', delim);
end
