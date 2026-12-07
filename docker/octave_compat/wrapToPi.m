function a = wrapToPi(a)
% Octave shim for Mapping Toolbox wrapToPi (same convention: pi stays pi, -pi -> -pi).
% Octave's mod() rejects complex-typed input; values can arrive complex-typed from
% barfoot_tro14/rot2vec.m (eig() of a rotation matrix returns complex eigenvectors).
if ~isreal(a)
  a = real(a);
end
q = (a < -pi) | (pi < a);
a(q) = mod(a(q) + pi, 2*pi) - pi;
end
