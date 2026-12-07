#!/bin/bash
# Runs one line of docker/experiments.txt: name|folder|reference|opts|set ; args: <line> <csv> <outdir>
IFS='|' read -r name folder ref opts set <<< "$1"
CSV=$2; OUT=$3
octave-cli --no-window-system --eval "source('/opt/acdcc/docker/octave_compat/setup.m'); run_experiment('$name', '$folder', '$ref', $opts, '$CSV')" > "$OUT/logs/$name.log" 2>&1
grep "^\[exp\]" "$OUT/logs/$name.log" || { echo "[exp] $name FAILED"; grep -m3 -A3 "^error" "$OUT/logs/$name.log"; }
