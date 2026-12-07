function tf = contains(s, pattern)
% Octave shim for MATLAB contains() (char or cellstr, char pattern).
if iscell(s), tf = cellfun(@(x) ~isempty(strfind(x, pattern)), s);
else, tf = ~isempty(strfind(s, pattern)); end
end
