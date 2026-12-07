# AC/DCC (ICRA 2020) -- dynamic camera cluster calibration, run headless in GNU Octave.
#
# Build:  docker build --progress=plain -t osrr/trailab__ac-dcc:demo .
# Run:    docker run --rm --cpus=3 --name osrr_acdcc osrr/trailab__ac-dcc:demo
#         (default: docker/run_demo.sh -> calibrates the bundled simulation and hardware
#          datasets and prints "[demo] RESULT: PASS|FAIL")
# Single experiment:
#         docker run --rm --cpus=3 osrr/trailab__ac-dcc:demo \
#           octave-cli --eval "addpath('/opt/acdcc/docker'); run_calibration('data/ijrr/simulation_exp/sensitivity_test/5E1P/', struct())"
# Figures: mount -v $PWD/out:/out (written as PNG by docker/run_demo.sh)
FROM ubuntu:24.04
ENV DEBIAN_FRONTEND=noninteractive OMP_NUM_THREADS=3 OPENBLAS_NUM_THREADS=3
RUN apt-get update && apt-get install -y --no-install-recommends \
      octave octave-statistics gnuplot-nox ghostscript fontconfig fonts-freefont-otf \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /opt/acdcc
COPY . /opt/acdcc
RUN chmod +x docker/run_demo.sh
CMD ["/opt/acdcc/docker/run_demo.sh"]
