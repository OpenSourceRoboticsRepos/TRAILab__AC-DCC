#!/bin/bash
# Headless AC/DCC replication demo (GNU Octave).
#   EXPS=quick (default): 5 experiments (sensitivity 5E1P, pose-loop vs reprojection with encoder
#                         noise, both hardware configurations)
#   EXPS=all            : all 19 bundled experiments in data/ijrr (sensitivity grid, config test,
#                         pose-loop vs reprojection, multi-camera, hardware)
#   JOBS=3              : parallel Octave processes (keep <= --cpus)
# Output: /out/results.csv (mount -v $PWD/out:/out), /out/logs/<name>.log, /out/sensitivity.png
set -u
EXPS=${EXPS:-quick}; JOBS=${JOBS:-3}; OUT=${OUT:-/out}
mkdir -p "$OUT/logs"; cd /opt/acdcc
# hardware data: the stored pixels are already undistorted (many lie outside the image), so the
# *_nodist camera files are used: config1 ships sensorParams_nodist.txt (3 cameras); config2 only
# ships sensorParams.txt (distorted camera1/camera3), so an equivalent nodist list is generated.
printf '%% config2 sensors without distortion\nstart:\ncamera1_nodist.yaml\ncamera3_nodist.yaml\nend:\n' > /tmp/config2_sensorParams_nodist.txt
CSV="$OUT/results.csv"
echo "name,n_train,train_s1,ref_train_s1,train_s2,ref_train_s2,test_s1,ref_test_s1,test_s2,ref_test_s2,rot_err_deg,ref_rot_err_deg,trans_err_m,ref_trans_err_m,train_seconds" > "$CSV"
grep -v '^#' docker/experiments.txt | awk -F'|' -v s="$EXPS" '(s=="all" || $5=="quick")' > /tmp/exps.txt
echo "[demo] Octave $(octave-cli --version | head -1 | awk '{print $4}'), $(wc -l < /tmp/exps.txt) experiments, $JOBS parallel jobs"
T0=$(date +%s)
xargs -d '\n' -P "$JOBS" -a /tmp/exps.txt -I{} /opt/acdcc/docker/run_one.sh {} "$CSV" "$OUT"
echo "[demo] wall time $(( $(date +%s) - T0 )) s"
octave-cli --no-window-system --eval "source('/opt/acdcc/docker/octave_compat/setup.m'); summarize_results('$CSV', '$OUT')" 2>&1 | grep -v "^warning\|^    "
