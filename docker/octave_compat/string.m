function s = string(x)
% Octave shim for MATLAB string(): Octave has no string class, keep char.
if isnumeric(x), s = num2str(x); else, s = char(x); end
end
