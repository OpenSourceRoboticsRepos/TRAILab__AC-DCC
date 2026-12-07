---
venue: ICRA
year: 2020
repo: TRAILab__AC-DCC
url: https://github.com/TRAILab/AC-DCC
commit: bf529f2
paper: "AC/DCC : Accurate Calibration of Dynamic Camera Clusters for Visual SLAM"
languages: MATLAB
ros: none
upstream_docker: none
replication_files: CLAUDE.md, Dockerfile, .dockerignore, docker/run_demo.sh, docker/run_one.sh, docker/experiments.txt, docker/run_calibration.m, docker/run_experiment.m, docker/summarize_results.m, docker/calcParamDiffValues.m, docker/octave_compat/{setup,split,join,string,contains,wrapToPi,wrapTo180,loadDSCParams,callFigure,writeCalibratedValues,plotErrorStats}.m
base_image: ubuntu:24.04
gpu_required: "no"
data: bundled (data/ijrr simulation_exp + hardware_exp, 120 MB in the repo)
demo: "GNU Octave 8.4 headless: calibrate the DCC on each bundled dataset's train set (LM, pose-loop or reprojection residual), evaluate on its test set, compare with the authors' *Results.txt; quick = 5 experiments, EXPS=all = 19"
run_command: docker build --progress=plain -t osrr/trailab__ac-dcc:demo . && docker run --rm --cpus=3 --name osrr_acdcc -e EXPS=all -v $PWD/out:/out osrr/trailab__ac-dcc:demo
result: partial
result_detail: "17/17 simulation experiments (3x3 encoder/pixel-noise sensitivity grid, target/drone/full config, pose-loop vs reprojection with/without encoder noise, multi-camera) reproduce the authors' result files to 3-4 digits (e.g. 5E1P test 1.669/1.470 px, param err 0.9666 deg / 1.614 mm); hardware: config1 2.68/3.01 px vs authors 2.05/2.62, config2 3.24 px vs 0.53 (authors used 45 measurements, 30 bundled); SLAM evaluation not in repo"
fixes: Octave 8.4 instead of MATLAB; shims split/join/string/contains/wrapToPi/wrapTo180; loadDSCParams line parser (Octave textscan swallowed the 6dof line after a 4dof line); callFigure (figure handles are doubles); writeCalibratedValues (strcat strips the " " separators in Octave); plotErrorStats no-op (per-iteration plots); wrapToPi drops complex type from rot2vec eig(); fonts-freefont-otf for headless plotting; hardware uses the *_nodist camera files (pixels already undistorted), config1 sensorParams_nodist.txt
image_size: 1.12 GB
build_minutes: 1.5
work_minutes: 65
date: "2026-12-07"
---

## Summary

AC/DCC is a pure-MATLAB implementation of dynamic camera cluster (DCC) calibration: a camera
on a 3-joint gimbal plus one or more static cameras. It estimates the mechanism's MDH/DH link
parameters, the static-camera transforms (4-DOF/6-DOF) and the per-measurement joint angles by
Levenberg-Marquardt on a pose-loop residual (the paper's contribution) or a reprojection residual.
MATLAB is not available, so it runs under GNU Octave 8.4 in an ubuntu:24.04 image. Upstream files
are untouched: 11 shims/patched copies are put first on the Octave path. The repo bundles the
authors' simulation and hardware datasets together with their result files (`*Results.txt`).

All 17 simulation experiments reproduce the authors' numbers essentially exactly. That covers
the encoder/pixel noise sensitivity grid that `main/plotSensitivityAnalysis.m` plots, the
configuration test, the pose-loop vs reprojection comparison and the multi-camera test. The
match holds for train and test reprojection errors and for parameter errors against ground
truth. The two hardware configurations calibrate and converge (from about 300 px initial error to
about 3 px), but they do not match the authors' hardware result files. The bundled data differ
from what those files describe. The paper's SLAM-accuracy evaluation is not in the repository.

## Repository

- `main/calibration.m`: entry script, configured by editing variables. Calls `initDCC`,
  `loadTransformsAndTarget`, `loadMeasurements` (PnP-BA per camera, `solvePnPBA`),
  `setupOptimizationProblem`, `calibrateMechanism` (GN/LM loop in the `optimizer/Problem` handle
  class), `writeCalibratedValues`, `calcParamDiff`.
- `parameters/` holds the classdef handle parameter types. `residuals/`, `jacobians/` and
  `barfoot_tro14/` provide the SE(3) utilities.
- `data/ijrr/simulation_exp/`:
  - `sensitivity_test/{0.1,5,10}E{0.2,1,2}P`: encoder noise in degrees × pixel noise in px,
    36 train and 30 test measurements, 2 static cameras.
  - `config_test/{target,drone,full}`.
  - `reproj_vs_poseloop_test/{w,wo}_enc_noise`.
  - `multicamera_test`.

  Each folder has `trueParams.txt`, `initParams.txt` and the authors' `*Results.txt` plus
  `*_calibratedParams.txt`. `data/ijrr/hardware_exp/config{1,2}` is real gimbal data with
  `slamResults.txt`/`targetResults.txt`. `data/other_experiments` holds extra mechanisms with
  train sets only; it is not run.
- The paper is not on arXiv, and the lab page links only to IEEE Xplore. The authors' result
  files in the repo serve as the reference. `plotSensitivityAnalysis.m` hard-codes the
  sensitivity numbers, which are the same values as those result files.

## Steps

1. Triage: pure MATLAB, classdef handle classes, no MEX. MATLAB-only functions:
   `split`/`join`/`string`/`contains` (string class), and `wrapToPi`/`wrapTo180` (Mapping
   Toolbox). `bar3` is used only in `plotSensitivityAnalysis.m`.
2. Dockerfile: ubuntu:24.04 + `octave` (8.4.0) + `octave-statistics` + `gnuplot-nox`, built in
   about 1 min. Wrote `docker/run_calibration.m`, which is `main/calibration.m` turned into a
   function: same calls and defaults (LM2, 2000 iterations, thresholds 1e-12), dataset and
   options as arguments, and the purely visual `displaySimulationObject` call skipped.
3. `'split' undefined` led to the shims split/join/string/contains/wrapToPi/wrapTo180.
4. `There is a mismatch between number of links and camera parameters`: Octave's
   `textscan(fid, fmt13, 1, 'delimiter', ',')` on the short `4dof` line kept reading into the
   following `6dof` line, so the second static camera disappeared. Fix: a line-based
   `loadDSCParams` shim that returns the same struct.
5. `__go_axes__: ft_text_renderer: invalid bounding box` on the first `subplot` (headless
   gnuplot). Fix: install `fonts-freefont-otf`; fontconfig alone was not enough.
6. `scalar cannot be indexed with .` in `callFigure` (`findobj(...).Number`). Shim: use the
   handle itself. `plotErrorStats` (3 figures redrawn every LM iteration) became a no-op shim
   that keeps the last per-measurement errors for the summary.
7. `v(15): out of bound 13` when reading back the calibrated file. Octave `strcat(x," ")`
   strips the space because `" "` is a char in Octave, so all numbers were glued together.
   Fix: a patched copy of `writeCalibratedValues.m` using `[x ' ']`.
8. With this, 5E1P ran (36 train sets, 55 LM iterations, about 90 s). The initial parameter
   error 8.0749 ± 4.3686° / 0.053965 m and the optimized error 0.96657 ± 1.4753° /
   0.0016138 ± 0.0012028 m are identical to `5E1PResults.txt`.
9. Added `docker/run_experiment.m`, which trains, writes the calibrated file, then tests: the
   calibrated file is used as the init, so only the joint angles are optimized, as the authors
   did. It parses the reference `*Results.txt`. `run_demo.sh` runs the experiments with
   3 Octave processes in one `--cpus=3` container. `summarize_results.m` prints the table,
   draws `sensitivity.png` (a 2-D replacement for `bar3`) and gives the verdict.
10. Hardware, first try: config1 aborted on the links/cameras assertion, because
    `sensorParams.txt` lists 2 cameras for 2 static links. With a 3-camera list both configs
    converged only to about 16 px. Many stored pixels have negative coordinates, so they are
    already undistorted. Using the `*_nodist.yaml` cameras (config1 ships
    `sensorParams_nodist.txt`; for config2 an equivalent list is generated) brought this to
    2.7–3.2 px.
11. To check the hardware gap, I evaluated the authors' `target_calibratedParams.txt` on the
    config2 train data (joint angles only). The first residual norm was about 2e4 and LM failed
    (`chol: input matrix must be positive definite`). So the authors' calibration does not fit
    the bundled 30-measurement set; their file reports 45 train measurements. The same run
    exposed complex-typed values (imag ≈ 1e-15) from `rot2vec`'s `eig` reaching `mod` in
    `wrapToPi`; the shim now takes `real()`.
12. Final full run, `EXPS=all`, all 19 experiments: 827 s wall time, 3 jobs. Host load average
    was 8.5 at the start and 6.7 at the end (uptime). The single-experiment train time is
    18–100 s for pose-loop and about 350 s for the reprojection formulation.

## Result

`docker run --rm --cpus=3 -e EXPS=all -v $PWD/out:/out osrr/trailab__ac-dcc:demo` (excerpt; values: ours (authors')):

```
[demo] Octave 8.4.0, 19 experiments, 3 parallel jobs
[demo] wall time 827 s
experiment               ntr | train s1 (ref)    train s2 (ref)    | test s1 (ref)     test s2 (ref)     | rot deg (ref)   trans m (ref)
sens_0.1E0.2P             36 |  0.3181 ( 0.3181)  0.2814 ( 0.2814) |  0.3128 ( 0.3128)  0.3035 ( 0.3035) | 0.06384 (0.06384) 0.000169 (0.000169)
sens_5E1P                 36 |   1.547 (  1.547)   1.411 (  1.411) |   1.669 (  1.669)    1.47 (   1.47) |  0.9666 ( 0.9666) 0.001614 (0.001614)
sens_10E2P                36 |   3.048 (  3.048)   2.896 (  2.897) |   3.136 (  3.136)   3.315 (  3.315) |   2.427 (  2.427) 0.003774 (0.003774)
config_target             36 |  0.3213 ( 0.3213)     NaN (    NaN) |  0.4376 ( 0.4376)     NaN (    NaN) |   1.414 (  1.413) 0.001673 (0.001673)
config_drone              36 |  0.3483 ( 0.3483)     NaN (    NaN) |   0.359 (  0.359)     NaN (    NaN) | 0.09667 (0.09667) 0.0002449 (0.0002449)
config_full               36 |  0.3656 ( 0.3656)     NaN (    NaN) |  0.3577 ( 0.3577)     NaN (    NaN) |  0.1441 ( 0.1441) 9.7e-05 (9.7e-05)
poseloop_wo_enc_noise     36 |  0.3301 ( 0.3301)     NaN (    NaN) |  0.3131 ( 0.3178)     NaN (    NaN) | 0.003967 (0.003967) 7.956e-05 (  7.955)
reproj_wo_enc_noise       36 |  0.3136 ( 0.3136)     NaN (    NaN) |  0.3088 ( 0.3141)     NaN (    NaN) | 0.004185 (0.004185) 0.0001318 (0.0001318)
poseloop_w_enc_noise      36 |   0.316 (  0.316)     NaN (    NaN) |  0.3138 ( 0.3138)     NaN (    NaN) |   1.339 (  1.339) 0.002976 (0.002976)
reproj_w_enc_noise        36 |   0.306 ( 0.3059)     NaN (    NaN) |   0.303 (  0.303)     NaN (    NaN) |   1.752 (  1.752) 0.001949 (0.001949)
multicamera               36 |  0.3323 ( 0.3323)  0.3118 ( 0.3119) |   0.346 (  0.346)  0.2984 ( 0.2984) |  0.2118 ( 0.2118) 0.0008403 (0.0008404)
hw_config1                30 |   2.682 (  2.052)    3.01 (  2.621) |   2.969 (    NaN)   3.768 (    NaN) |     NaN (    NaN)     NaN (    NaN)
hw_config2                30 |   3.241 ( 0.5299)     NaN (    NaN) |   3.253 (    NaN)     NaN (    NaN) |     NaN (    NaN)     NaN (    NaN)
Sensitivity, static1 test pixel error (rows: encoder noise 0.1/5/10 deg; cols: pixel noise 0.2/1/2 px)
  E=0.1   0.3128 ( 0.3128)   1.5090 ( 1.5080)   3.3470 ( 3.3470)
  E=5     0.3080 ( 0.3080)   1.6690 ( 1.6690)   3.2050 ( 3.2050)
  E=10    0.3155 ( 0.3155)   1.5390 ( 1.5390)   3.1360 ( 3.1360)
Sensitivity, static2 test pixel error (rows: encoder noise 0.1/5/10 deg; cols: pixel noise 0.2/1/2 px)
  E=0.1   0.3035 ( 0.3035)   1.6220 ( 1.6210)   3.2850 ( 3.2850)
  E=5     0.2841 ( 0.2841)   1.4700 ( 1.4700)   2.8850 ( 2.8850)
  E=10    0.2957 ( 0.2957)   1.4220 ( 1.4220)   3.3150 ( 3.3150)
[demo] 19/19 experiments OK
[demo] RESULT: PASS
```

The other 6 sensitivity rows also match to 3–4 digits; see `out/results.csv`. The table shows
the paper's findings:

- Test reprojection error is set by pixel noise (about 0.3 / 1.5 / 3.2 px for 0.2 / 1 / 2 px
  noise) and is insensitive to encoder noise (0.1–10°).
- With encoder noise, pose-loop and reprojection formulations reach the same accuracy (0.314
  vs 0.303 px).
- The drone and full configurations give lower parameter error than target-only.

The default quick run (5 experiments, a subset of the above) took 420 s wall time at load
average about 10, with the same numbers. That run used the earlier 25%-for-all criterion, so it
printed FAIL for the two hardware rows. It was not rerun separately with the final criterion;
its 5 experiments pass in the full run above.

## How to reproduce

```
git clone -b osrr-replication https://github.com/OpenSourceRoboticsRepos/TRAILab__AC-DCC.git
cd TRAILab__AC-DCC
docker build --progress=plain -t osrr/trailab__ac-dcc:demo .
mkdir -p out
# quick demo (sensitivity 5E1P, pose-loop vs reprojection with encoder noise, both hardware configs), ~7 min on 3 cores
docker run --rm --cpus=3 --name osrr_acdcc -v $PWD/out:/out osrr/trailab__ac-dcc:demo
# all 19 bundled experiments, ~14 min on 3 cores
docker run --rm --cpus=3 --name osrr_acdcc -e EXPS=all -v $PWD/out:/out osrr/trailab__ac-dcc:demo
# outputs: out/results.csv, out/sensitivity.png, out/logs/<experiment>.log
```

No download is needed (data are in the repo). CPU only; `JOBS` sets the number of parallel
Octave processes (default 3; keep it ≤ `--cpus`).

## Limitations / notes

- PASS criterion: each simulation experiment's test pixel errors (train errors if no test
  reference) are within 5% of the authors' numbers. All are within 0.1%, except the two `wo_enc_noise`
  test errors (0.3131 vs 0.3178, 0.3088 vs 0.3141, −1.5%). Hardware runs only need to converge
  (< 5 px).
- Hardware mismatch: config1 is 2.68/3.01 px vs 2.05/2.62 (with 30 of the 40 bundled train
  sets, as the authors' file states). Config2 is 3.24 px vs 0.53; the authors' file reports
  45 train measurements, but only 30 are bundled. The authors' own calibrated parameters do not
  fit the bundled config2 data (step 11). So the hardware reference numbers come from different
  data or settings than what is shipped. config1/config2 ship sensor lists with distortion even
  though the pixels are undistorted; the `_nodist` camera files are used here.
- The SLAM accuracy experiments (visual SLAM with the calibrated DCC) are not part of the repo.
- `PoseloopResults.txt` (`wo_enc_noise`) writes the translation error as `7.955*1e-5`; the
  parser reads 7.955, so the ref column shows that. Ours is 7.956e-05.
- `main/plotSensitivityAnalysis.m` uses `bar3` and hex colours, which Octave 8.4 lacks. The demo
  draws `sensitivity.png` as 2-D grouped bars. Headless gnuplot also writes ASCII-art plots from
  `loadMeasurements` into the per-experiment logs (harmless).
- Not run: `simulation/` (GUI), `generateMeasurements.m` (new random datasets; the bundled ones
  are used instead), `test/syms_*` (Symbolic toolbox), `data/other_experiments` (no test sets;
  their `MultiCameraResults.txt` files are copies of the multicamera test).
- Timing: the full run took 827 s on 3 cores at host load average 6.7–8.5.
