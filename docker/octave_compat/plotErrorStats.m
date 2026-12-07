function plotErrorStats(dcc_obj, avg_error)
% Octave/headless shim shadowing utils/plotErrorStats.m: the upstream version redraws three
% figures at every LM iteration. Here we only keep the last errors (used for the summary).
global ACDCC_LAST_ERR
ACDCC_LAST_ERR = avg_error;
end
