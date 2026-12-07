function res = run_calibration(folder, opts)
%% Headless, parameterised version of main/calibration.m (same calls, same defaults).
% folder: dataset folder relative to the repo root, e.g. 'data/ijrr/hardware_exp/config1/'
% opts fields (all optional): measurement_type ('train/'), num_measurements (50),
%   reproj_error_formulation (0 = pose-loop, 1 = reprojection), init_file ('initParams.txt'),
%   out_file (written calibrated params, default /tmp/<tag>_optimizedParams.txt),
%   true_file ('trueParams.txt' if it exists), max_iterations (2000), pixel_std (0.2),
%   reprojection_threshold (5), bad_meas_idxs ([])
global ACDCC_LAST_ERR
ACDCC_LAST_ERR = [];
root = fileparts(fileparts(mfilename('fullpath')));
cd(root);
d = struct('measurement_type','train/','num_measurements',50,'reproj_error_formulation',0, ...
           'init_file','initParams.txt','out_file','','true_file','trueParams.txt', ...
           'max_iterations',2000,'pixel_std',0.2,'reprojection_threshold',5,'bad_meas_idxs',[], ...
           'sensors_file','sensorParams.txt');
f = fieldnames(d);
for i=1:numel(f), if ~isfield(opts,f{i}), opts.(f{i}) = d.(f{i}); end, end
if isempty(opts.out_file)
  opts.out_file = fullfile(tempdir, [strrep(strtrim(folder),'/','_') 'optimizedParams.txt']);
end

opt_params.gradient_norm_threshold = 1e-12;
opt_params.step_norm_threshold = 1e-12;
opt_params.max_iterations = opts.max_iterations;
opt_params.success = 0;
opt_params.opt_type = 'LM2';

data_files.folder_path = folder;
data_files.measurement_type = opts.measurement_type;
data_files.real_image_path = strcat(folder,'train_real_images/');
data_files.transforms_file_path = strcat(folder,'transforms.txt');
data_files.target_file_path = strcat(folder,'targetParams.txt');
data_files.sensors_file_path = abspath(folder, opts.sensors_file);
data_files.calibration_params_file_path = abspath(folder, opts.init_file);
data_files.true_params_file_path = abspath(folder, opts.true_file);
data_files.optimized_params_file_path = opts.out_file;
data_files.use_random_pts = 0;

dcc_obj = initDCC(data_files);
dcc_obj = loadTransformsAndTarget(data_files, dcc_obj);
dcc_obj.reprojection_threshold = opts.reprojection_threshold;
dcc_obj.data_files = data_files;
dcc_obj.optimize_theta_flag = sum(dcc_obj.optimize_theta_flag_vec)>0;
dcc_obj.add_identity_residual = 0;
dcc_obj.bad_meas_idxs = opts.bad_meas_idxs;
dcc_obj.show_real_world_images = 0;
dcc_obj.use_random_points = 0;
dcc_obj.num_measurements = opts.num_measurements;
dcc_obj.reproj_error_formulation = opts.reproj_error_formulation;
dcc_obj.pixel_noise.mean = 0;
dcc_obj.pixel_noise.std_dev = opts.pixel_std;

[measurement_set, dcc_obj] = loadMeasurements(dcc_obj);
opt_problem = setupOptimizationProblem(dcc_obj, measurement_set);
opt_problem.opt_params = opt_params;
% (main/calibration.m displays the DCC at zero angles here: skipped, purely visual)
dcc_obj.caz = 0; dcc_obj.cel = 0;

t0 = tic;
[dcc_obj, opt_problem] = calibrateMechanism(dcc_obj, opt_problem, measurement_set);
res.seconds = toc(t0);
if contains(data_files.measurement_type,'train')   % as in main/calibration.m
  writeCalibratedValues(dcc_obj, opt_problem);
end

% Final per-static-camera average pixel error (what plotErrorStats shows; captured by the shim)
e = ACDCC_LAST_ERR.avg_pixel_error;
res.num_meas = numel(measurement_set);
res.pix_mean = zeros(1,size(e,2)); res.pix_std = res.pix_mean;
for c=1:size(e,2)
  res.pix_mean(c) = mean(e(:,c)); res.pix_std(c) = std(e(:,c));
  printf('[calib] %s static%d: optimized pixel error mean=%.4f std=%.4f (%d measurement sets)\n', ...
         folder, c, res.pix_mean(c), res.pix_std(c), res.num_meas);
end
res.param = [];
if contains(data_files.measurement_type,'train') && exist(data_files.true_params_file_path,'file')
  disp('Difference between true and initial values');
  calcParamDiff(data_files.true_params_file_path, data_files.calibration_params_file_path);
  disp('Difference between true and optimized values');
  [res.rot_mean, res.rot_std, res.trans_mean, res.trans_std] = calcParamDiffValues(data_files.true_params_file_path, data_files.optimized_params_file_path);
  printf('[calib] parameter error: rot %.4f +- %.4f deg, trans %.6f +- %.6f m\n', res.rot_mean, res.rot_std, res.trans_mean, res.trans_std);
end
res.out_file = opts.out_file;
end

function p = abspath(folder, f)
% file names are relative to the dataset folder unless absolute
if ~isempty(f) && f(1) == '/', p = f; else, p = strcat(folder, f); end
end
