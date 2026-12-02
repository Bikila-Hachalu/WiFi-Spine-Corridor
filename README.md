# WiFi Coverage and Capacity Planning — UD Spine Corridor

MATLAB 3-D ray-tracing study for planning WiFi along the curved, glass-and-stone Spine Corridor at the University of Dubai.
Author: Bikila Hachalu Bekele (2026)

## What it does
1. Builds a 3-D model of the corridor (glass outer wall, stone inner wall, concrete floor, ceiling board) and exports it as glTF.
2. Ray-traces 30 candidate access-point (AP) positions at 2.4 and 5 GHz (shooting and bouncing rays, up to 3 reflections) over a 1,200-point receiver grid.
3. Sizes the network by user capacity, picks AP positions, plans channels by graph colouring, and evaluates RSSI and SINR.

## Key results
- Peak load of about 135 active clients needs **4 dual-band APs**; 1 AP would cover the corridor but not carry the load.
- APs on the stone wall at 12, 44, 76 and 108 m; each serves 23–27% of the corridor.
- Channels: 2.4 GHz 1/6/11 (4th AP's 2.4 GHz radio off); 5 GHz 36/52/100/116.
- RSSI ≥ -67 dBm on 99.6% (2.4 GHz) and 100% (5 GHz) of the corridor.
- 2.4 GHz SINR ≥ 25 dB on 100% of the corridor (82% with all four 2.4 GHz radios on).

## How to run (MATLAB R2026b + Communications Toolbox)
1. Edit corridor dimensions and settings in `spine_params.m`.
2. `run_spine_study` — builds the model and ray-traces (about 16 min); saves `spine_results.mat`.
3. `analyze_spine_study` — AP selection, channel plan, figures and `results_summary.txt`.
4. `publish('report_spine_study.m','pdf')` — full PDF report.

## Note
Corridor dimensions (120 m × 10 m × 9 m, radius 150 m) are estimates; validation with on-site measurements is in progress.
