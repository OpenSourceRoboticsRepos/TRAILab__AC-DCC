function run_experiment(name, folder, ref_file, opts, out_csv)
%% Train (calibrate) on <folder>/train, then evaluate on <folder>/test (joint angles re-estimated,
% calibration fixed), as the authors did for their *Results.txt files. Prints one [exp] line and
% appends it to out_csv. ref_file: the authors' results file in <folder> ('' if none).
if nargin < 4 || isempty(opts), opts = struct(); end
root = fileparts(fileparts(mfilename('fullpath')));
calib = fullfile(tempdir, [name '_calibratedParams.txt']);
o = opts; o.measurement_type = 'train/'; o.out_file = calib;
tr = run_calibration(folder, o);
te = [];
if exist(fullfile(root, folder, 'test'), 'dir')
  o = opts; o.measurement_type = 'test/'; o.init_file = calib;   % absolute path
  o.true_file = 'none';
  te = run_calibration(folder, o);
end
ref = parse_results(fullfile(root, folder, ref_file));
f = @(v,i) iff(v, i);
line = sprintf('%s,%d,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%.0f', name, tr.num_meas, ...
  f(tr.pix_mean,1), f(ref.train,1), f(tr.pix_mean,2), f(ref.train,2), ...
  fte(te,1), f(ref.test,1), fte(te,2), f(ref.test,2), ...
  fnum(tr,'rot_mean'), num(ref.rot), fnum(tr,'trans_mean'), num(ref.trans), tr.seconds);
printf('[exp] %s\n', line);
fid = fopen(out_csv, 'a'); fprintf(fid, '%s\n', line); fclose(fid);
end

function s = iff(v, i), if numel(v) >= i && ~isnan(v(i)), s = sprintf('%.4g', v(i)); else, s = ''; end, end
function s = fte(te, i), if isempty(te), s = ''; else, s = iff(te.pix_mean, i); end, end
function s = num(x), if isempty(x) || isnan(x), s = ''; else, s = sprintf('%.4g', x); end, end
function s = fnum(r, f), if isfield(r, f), s = num(r.(f)); else, s = ''; end, end

function ref = parse_results(p)
% Reads 'Optimized Train/Test Pixel Error' static means and 'Optimized Variable Error' means.
ref = struct('train', [], 'test', [], 'rot', NaN, 'trans', NaN);
if ~exist(p, 'file') || isdir(p), return; end
L = strtrim(strsplit(fileread(p), "\n"));
sec = '';
for k = 1:numel(L)
  l = L{k};
  if strncmp(l, 'Optimized Train Pixel Error', 27), sec = 'train';
  elseif strncmp(l, 'Optimized Test Pixel Error', 26), sec = 'test';
  elseif strncmp(l, 'Optimized Variable Error', 24), sec = 'var';
  elseif ~isempty(l) && l(end) == ':' && isempty(strfind(l, 'Mean')) && isempty(strfind(l, 'Std')), sec = '';
  end
  t = regexp(l, '^(Static\d*|Rot|Trans) Mean[^:]*:\s*([-0-9.eE]+)', 'tokens', 'once');
  if isempty(t), continue; end
  v = str2double(t{2});
  switch sec
    case {'train', 'test'}, if strncmp(t{1}, 'Static', 6), ref.(sec)(end+1) = v; end
    case 'var', if strcmp(t{1}, 'Rot'), ref.rot = v; elseif strcmp(t{1}, 'Trans'), ref.trans = v; end
  end
end
end
