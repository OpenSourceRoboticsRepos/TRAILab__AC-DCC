# CLAUDE.md

## What this is

MATLAB code for **AC/DCC: Accurate Calibration of Dynamic Camera Clusters for Visual SLAM**
(Rebello, Fung, Waslander, ICRA 2020). A dynamic camera cluster (DCC) is a camera on an
actuated mechanism (gimbal / pan-tilt, N revolute joints) plus one or more static cameras.
The code calibrates the mechanism's kinematic parameters (modified-DH for the moving
camera, DH links, 4-DOF or 6-DOF static-camera-to-base transforms) and the per-measurement
joint angles, by Gauss-Newton / Levenberg-Marquardt on either a **pose-loop** residual (the
paper's contribution) or a reprojection residual, using target observations from all cameras.

## Layout

- `main/calibration.m` - entry script (edit the variables at the top: dataset folder,
  `num_measurements`, `reproj_error_formulation`, ...). `generateEnv.m` /
  `generateMeasurements.m` make simulated datasets, `plotSensitivityAnalysis.m` plots the
  paper's sensitivity numbers (hard-coded), `liveVisualization.m` is interactive.
- `loaders/` - text-file readers: `initParams.txt` / `trueParams.txt` (link parameters:
  `mdh|dh|4dof|6dof, values..., offset, optimise flags, bounds`), `sensorParams.txt` (camera
  YAMLs), `transforms.txt`, `targetParams.txt`, measurements `<split>/<n>_<camera>.txt`
  (T_CW, covariance, target points + pixels, gimbal angles).
- `optimizer/` - `Problem` (handle class: residual/Jacobian assembly, GN/LM1/LM2 solver),
  `ParameterContainer`, `OptimizationParameter`.
- `parameters/` - one handle class per parameter type (DH/MDH/4-DOF/Transformation/Rotation)
  with `update` on the manifold; `PinholeCamera`.
- `residuals/` (`DCCPoseLoopResidual`, `DCCReprojectionResidual`), `jacobians/`,
  `barfoot_tro14/` (SE(3) utilities from Barfoot & Furgale TRO 2014), `utils/`
  (`initDCC`, `setupOptimizationProblem`, `calibrateMechanism` = the iteration loop,
  `writeCalibratedValues`, `calcParamDiff`, plotting).
- `data/ijrr/simulation_exp/` - simulated datasets with the authors' results files
  (`*Results.txt`): `sensitivity_test/{0.1,5,10}E{0.2,1,2}P` (encoder noise deg x pixel noise px),
  `config_test/{target,drone,full}`, `reproj_vs_poseloop_test/{w,wo}_enc_noise`,
  `multicamera_test`. `data/ijrr/hardware_exp/config{1,2}` - real gimbal data.
  `data/other_experiments/` - extra simulated mechanisms (no test sets).
- `test/` - Jacobian checks; `syms_*` need the Symbolic toolbox. `simulation/` - GUI.
- `external/aprilgridExtractor.py` - helper to extract AprilGrid detections (not needed here).

## Running (MATLAB)

`cd` to the repo root, add all folders to the path, edit `main/calibration.m`, run it.
Calibrated parameters are written to `optimizedParams.txt` in the dataset folder (train runs);
for a test run, point `calibration_params_file_path` to the calibrated file (only joint angles
are then optimised) and set `measurement_type = 'test/'`.

## Docker (replication, GNU Octave 8.4, CPU only, headless)

```
docker build --progress=plain -t osrr/trailab__ac-dcc:demo .
docker run --rm --cpus=3 --name osrr_acdcc -v $PWD/out:/out osrr/trailab__ac-dcc:demo            # quick: 5 experiments
docker run --rm --cpus=3 --name osrr_acdcc -e EXPS=all -v $PWD/out:/out osrr/trailab__ac-dcc:demo # all 19 data/ijrr experiments
```

- `docker/run_demo.sh` runs the lines of `docker/experiments.txt` (3 Octave processes in
  parallel, `JOBS`), each via `docker/run_one.sh` -> `docker/run_experiment.m`: calibrate on
  `train/` with `docker/run_calibration.m` (a parameterised, plot-free copy of
  `main/calibration.m` calling the same upstream functions), then evaluate on `test/` with the
  calibration fixed, and compare with the authors' `*Results.txt` (optimised train/test pixel
  error per static camera, parameter error vs `trueParams.txt`). `docker/summarize_results.m`
  prints the table, writes `out/results.csv`, `out/sensitivity.png`, `out/logs/*.log`, and
  `[demo] RESULT: PASS|FAIL` (PASS = every simulation experiment within 5% of the authors' pixel errors, hardware runs converged).
- Octave compatibility (`docker/octave_compat/`, put first on the path by `setup.m`; upstream
  files untouched): `split`, `join`, `string`, `contains`, `wrapToPi`, `wrapTo180` shims;
  `loadDSCParams` (line-based parser, Octave textscan swallowed the 6dof line after a 4dof
  line), `callFigure` (figure handles are doubles in Octave), `writeCalibratedValues` (strcat
  strips the `" "` separators in Octave), `plotErrorStats` (no per-iteration plotting; keeps the
  final per-measurement errors for the summary).
- Hardware data: the stored pixels are already undistorted (many lie outside the image), so the
  `*_nodist.yaml` cameras are used: config1 via its own `sensorParams_nodist.txt` (its
  `sensorParams.txt` lists only 2 cameras for 2 static links -> assertion error), config2 via a
  generated list (camera1_nodist, camera3_nodist). With the distorted YAMLs the hardware
  calibrations end at ~16 px instead of ~3 px.
- Simulation results are bit-for-bit the authors' `*Results.txt` numbers; hardware results do not
  match the authors' files (config1 2.7/3.0 px vs 2.05/2.62, config2 3.2 px vs 0.53 px, which was
  computed from 45 measurements while only 30 are bundled), so only convergence is checked.
- `plotSensitivityAnalysis.m` needs `bar3` (not in Octave); the demo draws a 2-D bar chart instead.
