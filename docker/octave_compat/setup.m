% Path setup: repo folders, then the compatibility shims first.
root = '/opt/acdcc';
dirs = {'barfoot_tro14','jacobians','loaders','optimizer','parameters','residuals','utils','main','docker'};
for i=1:numel(dirs), addpath(genpath(fullfile(root,dirs{i}))); end
addpath(fullfile(root,'docker','octave_compat'));   % shims shadow upstream helpers
pkg load statistics
warning('off','all'); graphics_toolkit('gnuplot');
set(0,'defaultfigurevisible','off');
warning('off','all');
