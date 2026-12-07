function a = wrapTo180(a)
% Octave shim for Mapping Toolbox wrapTo180.
q = (a < -180) | (180 < a);
a(q) = mod(a(q) + 180, 360) - 180;
end
