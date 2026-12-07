function callFigure(figure_name)
% Octave shim shadowing utils/callFigure.m: Octave figure handles are plain doubles,
% so findobj(...).Number (MATLAB graphics objects) is replaced by the handle itself.
h = findobj('type','figure','name',figure_name);
if isempty(h)
    figure('Name',figure_name);
else
    figure(h(1));
end
end
