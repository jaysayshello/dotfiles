#!/bin/bash
# yabai-style window placement for Hyprland (ported from ~/.yabai_center.sh and skhd --grid binds).
#
#   yabai-window.sh grid ROWS:COLS:X:Y:W:H   float the active window and place it on a grid of the
#                                            usable area (screen minus bar and outer gaps), like yabai --grid
#   yabai-window.sh center W H               toggle float; when it becomes floating, size it W x H and center it
#   yabai-window.sh pip                      toggle picture-in-picture: float + pin + grid 5:5:4:0:1:1

set -euo pipefail

win=$(hyprctl activewindow -j)
addr=$(jq -r '.address // empty' <<<"$win")
[[ -n $addr ]] || exit 0
floating=$(jq -r '.floating' <<<"$win")
pinned=$(jq -r '.pinned' <<<"$win")
sel="window = \"address:$addr\""

dsp() { hyprctl dispatch "$1" >/dev/null; }

float_on() { [[ $floating == true ]] || dsp "hl.dsp.window.float({ action = \"enable\", $sel })"; }

grid() {
  local rows cols gx gy gw gh
  IFS=: read -r rows cols gx gy gw gh <<<"$1"

  local mon gaps_out gap_in
  mon=$(hyprctl monitors -j | jq --argjson id "$(jq '.monitor' <<<"$win")" '.[] | select(.id == $id)')
  gaps_out=$(hyprctl getoption general:gaps_out -j | jq -r '.css')   # top right bottom left
  gap_in=$(hyprctl getoption general:gaps_in -j | jq -r '.css' | awk '{print $1}')

  local geo
  geo=$(jq -r --arg gaps "$gaps_out" --argjson gi "$gap_in" \
    --argjson rows "$rows" --argjson cols "$cols" \
    --argjson gx "$gx" --argjson gy "$gy" --argjson gw "$gw" --argjson gh "$gh" '
    ($gaps | split(" ") | map(tonumber)) as [$gt, $gr, $gb, $gl]
    | .reserved as [$rl, $rt, $rr, $rb]
    | (.x + $rl + $gl) as $x0
    | (.y + $rt + $gt) as $y0
    | ((.width / .scale) - $rl - $rr - $gl - $gr) as $aw
    | ((.height / .scale) - $rt - $rb - $gt - $gb) as $ah
    | ($aw / $cols) as $cw | ($ah / $rows) as $ch
    | ($x0 + $gx * $cw + (if $gx > 0 then $gi else 0 end)) as $l
    | ($x0 + ($gx + $gw) * $cw - (if $gx + $gw < $cols then $gi else 0 end)) as $r
    | ($y0 + $gy * $ch + (if $gy > 0 then $gi else 0 end)) as $t
    | ($y0 + ($gy + $gh) * $ch - (if $gy + $gh < $rows then $gi else 0 end)) as $b
    | "\($l | floor) \($t | floor) \($r - $l | floor) \($b - $t | floor)"' <<<"$mon")

  local x y w h
  read -r x y w h <<<"$geo"
  float_on
  dsp "hl.dsp.window.resize({ x = $w, y = $h, $sel })"
  dsp "hl.dsp.window.move({ x = $x, y = $y, $sel })"
}

case ${1:-} in
  grid)
    grid "$2"
    ;;
  center)
    if [[ $floating == true ]]; then
      dsp "hl.dsp.window.float({ action = \"disable\", $sel })"
    else
      float_on
      dsp "hl.dsp.window.resize({ x = ${2:-2000}, y = ${3:-1500}, $sel })"
      dsp "hl.dsp.window.center({ $sel })"
    fi
    ;;
  pip)
    if [[ $pinned == true ]]; then
      dsp "hl.dsp.window.pin({ $sel })"
    else
      grid 5:5:4:0:1:1
      dsp "hl.dsp.window.pin({ $sel })"
    fi
    ;;
  *)
    echo "usage: $0 grid ROWS:COLS:X:Y:W:H | center W H | pip" >&2
    exit 1
    ;;
esac
