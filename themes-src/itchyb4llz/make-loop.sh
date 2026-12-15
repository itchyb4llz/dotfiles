#!/bin/bash
# make-loop.sh <tropic_island_*.jpg> <out.mp4> [seconds-to-render] [loop-seconds]
#
# Builds an itchyb4llz background loop from one of the tropic island paintings:
# the sea ripples, glints and carries drifting light, the high clouds drift and
# billow, and the island stays still. Output is 2560x1440 (the most Omarchy's
# wallpaper daemon plays) and loops seamlessly: every motion term is periodic
# in L seconds. Takes several minutes per loop. The results live in
# .config/omarchy/themes/itchyb4llz/backgrounds/loops/, named after their still:
#   ./make-loop.sh tropic_island_day.jpg ../../.config/omarchy/themes/itchyb4llz/backgrounds/loops/2-tropic-island-day.mp4
#
# OFFSET=<seconds> starts the render that far into the loop (for previews).
set -euo pipefail
in=$1 out=$2 dur=${3:-24} L=${4:-24} OFF=${OFFSET:-0}
H0=1114 # horizon row (at 2560x1440)

W="(2*PI*(T+$OFF)/$L)"
D="(Y-$H0)"
N="clip(($D-4)/322,0,1)" # 0 at the horizon, 1 at the bottom edge

# Sea: perspective ripples (finer toward the horizon).
A="(14*pow($N,1.3))"
WDX="($A*(0.7*sin(5500/($D+8)+2*$W+X*0.002)+0.5*sin(3100/($D+8)-3*$W-X*0.0013)))"
WDY="(0.4*$A*sin(4200/($D+8)+4*$W+X*0.0009))"
# Light bands sweeping across the sea.
LB="(0.12*pow($N,0.7)*(0.6*sin(2600/($D+8)-2*$W+X*0.0015)+0.4*sin(1700/($D+8)+3*$W-X*0.001)))"
# Glints: sparse bright spots where three moving wave patterns peak together.
GL="(1.4*pow($N,0.5)*pow(max(0,sin(9000/($D+8)+5*$W+X*0.011)*sin(X*0.047-6000/($D+8)-4*$W)*sin(X*0.0173+2300/($D+8)+3*$W)),9))"
SEA="(1+$LB+$GL)"

# Clouds: high in the sky, plus the cloud left of the island. The low clouds
# behind the island stay put.
CW="max(clip((500-Y)/60,0,1),clip((1230-X)/60,0,1)*clip((620-Y)/40,0,1))"
# Drift with a per-row phase offset so the clouds billow instead of sliding rigidly.
SDX="($CW*(60*sin($W+Y*0.0025)+6*sin(3*$W+Y*0.011)))"
SDY="($CW*3*sin(2*$W+X*0.003))"

DX="if(gt(Y,$H0),$WDX,$SDX)"
DY="if(gt(Y,$H0),$WDY,$SDY)"
GAIN="if(gt(Y,$H0),$SEA,1)"
# Mirror at the left and right edges so edge clouds don't smear.
SX="(abs(W-1-abs(X-($DX)-(W-1))))"
SY="(Y+$DY)"

geq=""
for c in r g b; do
  geq+="$c='clip($c($SX,$SY)*$GAIN,0,255)':"
done

ffmpeg -hide_banner -loglevel error -stats -y -loop 1 -framerate 24 -i "$in" -t "$dur" \
  -vf "scale=2560:1440:flags=lanczos,format=gbrp,geq=${geq}interpolation=bilinear,format=yuv420p" \
  -c:v libx264 -preset slow -crf 22 -tune film -movflags +faststart -an "$out"
