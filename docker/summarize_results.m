function summarize_results(csv, outdir)
%% Prints the comparison with the authors' result files, draws the sensitivity figure and the verdict.
fid = fopen(csv); hdr = strsplit(fgetl(fid), ','); rows = {};
while true, l = fgetl(fid); if ~ischar(l), break; end, rows{end+1} = strsplit(l, ',', 'CollapseDelimiters', false); end
fclose(fid);
col = @(n) find(strcmp(hdr, n));
val = @(r, n) str2double(r{col(n)});
ok_all = true; n_ok = 0;
printf('\n%-22s %5s | %-17s %-17s | %-17s %-17s | %-15s %-17s\n', 'experiment', 'ntr', 'train s1 (ref)', 'train s2 (ref)', 'test s1 (ref)', 'test s2 (ref)', 'rot deg (ref)', 'trans m (ref)');
for k = 1:numel(rows)
  r = rows{k};
  pr = @(a, b) sprintf('%7.4g (%7.4g)', val(r, a), val(r, b));
  printf('%-22s %5s | %s %s | %s %s | %s %s\n', r{1}, r{2}, pr('train_s1','ref_train_s1'), pr('train_s2','ref_train_s2'), ...
         pr('test_s1','ref_test_s1'), pr('test_s2','ref_test_s2'), pr('rot_err_deg','ref_rot_err_deg'), pr('trans_err_m','ref_trans_err_m'));
  % verdict. Simulation: test pixel errors (or train ones when the reference has no test numbers)
  % within 5% of the authors' values. Hardware (hw_*): the bundled train sets differ from the ones
  % behind the authors' files (e.g. config2: 30 vs 45 measurements), so only convergence is
  % required (all optimised train pixel errors < 5 px, from ~300 px at initialisation).
  if strncmp(r{1}, 'hw_', 3)
    v = [val(r,'train_s1') val(r,'train_s2')]; v = v(~isnan(v));
    ok = ~isempty(v) && all(v < 5);
    printf('    -> %s\n', ifelse_str(ok, 'converged (< 5 px; authors'' value shown for reference only)', 'NOT CONVERGED'));
  else
    pairs = {'test_s1','ref_test_s1';'test_s2','ref_test_s2'};
    if all(isnan([val(r,'ref_test_s1') val(r,'ref_test_s2')])), pairs = {'train_s1','ref_train_s1';'train_s2','ref_train_s2'}; end
    ok = true; m = 0;
    for p = 1:2
      a = val(r, pairs{p,1}); b = val(r, pairs{p,2});
      if ~isnan(b), m = m + 1; ok = ok && ~isnan(a) && abs(a - b) <= 0.05 * b; end
    end
    ok = ok && m > 0;
    printf('    -> %s\n', ifelse_str(ok, 'match (within 5% of authors'' pixel error)', 'MISMATCH'));
  end
  n_ok = n_ok + ok; ok_all = ok_all && ok;
end
% sensitivity grid (test pixel error), like main/plotSensitivityAnalysis.m (bar3 is not in Octave)
E = {'0.1','5','10'}; P = {'0.2','1','2'};
S = nan(3,3,2); R = S;
for k = 1:numel(rows)
  t = regexp(rows{k}{1}, '^sens_([0-9.]+)E([0-9.]+)P$', 'tokens', 'once');
  if isempty(t), continue; end
  i = find(strcmp(E, t{1})); j = find(strcmp(P, t{2}));
  S(i,j,:) = [val(rows{k},'test_s1') val(rows{k},'test_s2')];
  R(i,j,:) = [val(rows{k},'ref_test_s1') val(rows{k},'ref_test_s2')];
end
if any(~isnan(S(:)))
  for c = 1:2
    printf('\nSensitivity, static%d test pixel error (rows: encoder noise 0.1/5/10 deg; cols: pixel noise 0.2/1/2 px)\n', c);
    for i = 1:3, printf('  E=%-4s ', E{i}); printf('%7.4f (%7.4f)  ', [S(i,:,c); R(i,:,c)]); printf('\n'); end
  end
  try
    h = figure('visible', 'off');
    for c = 1:2
      subplot(1, 2, c); bar([S(:,:,c)'; R(:,:,c)']); grid on;
      set(gca, 'xticklabel', {'P0.2','P1','P2','ref P0.2','ref P1','ref P2'});
      legend({'E 0.1 deg','E 5 deg','E 10 deg'}, 'location', 'northwest');
      ylabel('test reprojection error (px)'); title(sprintf('Static %d camera', c));
    end
    print(h, '-dpng', '-r80', fullfile(outdir, 'sensitivity.png'));
    printf('[demo] wrote %s\n', fullfile(outdir, 'sensitivity.png'));
  catch err
    printf('[demo] figure not written: %s\n', err.message);
  end
end
printf('\n[demo] %d/%d experiments OK\n', n_ok, numel(rows));
printf('[demo] RESULT: %s\n', ifelse_str(ok_all && numel(rows) > 0, 'PASS', 'FAIL'));
end
function s = ifelse_str(c, a, b), if c, s = a; else, s = b; end, end
