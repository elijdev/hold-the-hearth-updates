#!/bin/bash
# Tries the app on simulated devices: start screen, a minute of play, and whether progress survives.
#   test/run.sh <ThreeFiresLeft.app> <folder for pictures> iOS-26-2 "iPhone 17 Pro" "iPhone 17 Pro:side" ...
set -u
app=$1 out=$2 ios=$3; shift 3
here=$(cd "$(dirname "$0")" && pwd) id=com.ottermeow.threefiresleft bad=0
mkdir -p "$out"
# simctl sometimes hangs for good, so no call gets more than three minutes.
xcrun() { perl -e 'alarm shift; exec @ARGV' 180 xcrun "$@"; }
seed='{"runs":6,"learn":3,"lesson":3,"tutor":2,"taught":true,"embers":777,"night":1,"heroes":["ash"],"hero":"ash"}'
shot() { xcrun simctl io "$dev" screenshot --type=jpeg "$out/$tag-$1.jpg" >/dev/null 2>&1; }
until_says() { for _ in $(seq "$2"); do grep -q "$1" "$log" && return 0; sleep 1; done; return 1; }
for what in "$@"; do
  name=${what%%:*} side=; [[ $what == *:side ]] && side=1
  tag=$(echo "$what" | tr ' :()' '-' ) printed=$out/$tag.log
  echo "::group::$what"
  dev=$(xcrun simctl create "test $tag" "$name" "com.apple.CoreSimulator.SimRuntime.$ios") || { bad=1; continue; }
  echo "$(date +%T) made"; xcrun simctl boot "$dev"; xcrun simctl bootstatus "$dev" -b >/dev/null
  xcrun simctl install "$dev" "$app"
  shot 0-before # the first picture of a new device can take a minute, so it is not taken during the game
  log=$(xcrun simctl get_app_container "$dev" $id data)/Documents/probe.txt; mkdir -p "$(dirname "$log")"; : > "$log"
  export SIMCTL_CHILD_HTH_SAVE=$seed SIMCTL_CHILD_HTH_SCRIPT="$(cat "$here/play.js")"
  [[ $side ]] && export SIMCTL_CHILD_HTH_SIDE=1 || unset SIMCTL_CHILD_HTH_SIDE
  command xcrun simctl launch --console-pty "$dev" $id > "$printed" 2>&1 &
  echo "$(date +%T) opened"; sleep 8
  # An app that is gone by now has crashed. Say why instead of waiting for it.
  if ! kill -0 $! 2>/dev/null && ! grep -q 'PROBE result' "$log"; then
    echo "$what: ended by itself"; tail -40 "$printed"; sleep 10
    for f in "$HOME"/Library/Logs/DiagnosticReports/ThreeFiresLeft*.ips; do [[ -f $f ]] && head -c 9000 "$f"; done
    xcrun simctl delete "$dev"; echo "::endgroup::"; bad=1; continue
  fi
  until_says 'PROBE title\|did not start' 200 || bad=1
  sleep 2; shot 1-title; echo "$(date +%T) title"; touch "$(dirname "$log")/go" # the app waits for this before it plays
  sleep 19; shot 2-play; shot 3-play; echo "$(date +%T) played"
  until_says 'PROBE result' 150 || bad=1
  sleep 9; shot 6-ad
  xcrun simctl terminate "$dev" $id; unset SIMCTL_CHILD_HTH_SAVE
  # Progress: after closing the app, and again after iOS has thrown away the web view's storage.
  export SIMCTL_CHILD_HTH_SCRIPT='return "embers kept: " + JSON.parse(localStorage.getItem("hold-the-hearth.v1")).embers'
  for again in closed emptied; do
    [[ $again == emptied ]] && rm -rf "$(xcrun simctl get_app_container "$dev" $id data)/Library/WebKit"
    mv "$log" "$log.1"; : > "$log"; xcrun simctl launch "$dev" $id >/dev/null
    until_says 'PROBE result' 220 || bad=1
    echo "$again: $(grep 'PROBE result' "$log")"; grep -q 'embers kept: 7' "$log" || bad=1
    [[ $again == closed ]] && mv "$log.1" "$out/$tag.txt"
    xcrun simctl terminate "$dev" $id
  done
  xcrun simctl launch "$dev" com.apple.springboard >/dev/null 2>&1; sleep 2; shot 5-home
  log=$out/$tag.txt; cat "$log"; grep -q '"playing":true' "$log" && grep -q '"faults":\[\]' "$log" || bad=1
  xcrun simctl shutdown "$dev"; xcrun simctl delete "$dev"
  # The pictures also go into the log, small, for whoever can read the log but not download the files.
  for i in 1-title 2-play 3-play 6-ad 5-home; do sips -Z 1000 -s format jpeg -s formatOptions 60 "$out/$tag-$i.jpg" --out /tmp/small.jpg >/dev/null && echo "PICTURE $tag-$i $(base64 -i /tmp/small.jpg | tr -d '\n')"; done
  echo "::endgroup::"; echo "$what: $(grep 'PROBE result' "$log")"
done
exit $bad
