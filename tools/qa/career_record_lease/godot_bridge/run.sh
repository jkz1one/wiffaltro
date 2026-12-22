#!/usr/bin/env sh
# Against the same editor API used by the project; no player profile is used.
set -eu
umask 077
ulimit -c 0
case "${1:-}" in /*) godot=$1 ;; *) echo 'Pass the absolute path to the pinned Godot editor' >&2; exit 2 ;; esac
repo=$(CDPATH= cd -- "$(dirname "$0")/../../../.." && pwd)
here="$repo/tools/qa/career_record_lease/godot_bridge"
out=$(mktemp -d)
trap 'rm -rf -- "$out"' EXIT HUP INT TERM
mkdir "$out/home" "$out/data" "$out/cache" "$out/config" "$out/CareerBridgeFixture"
HOME="$out/home"; XDG_DATA_HOME="$out/data"; XDG_CACHE_HOME="$out/cache"; XDG_CONFIG_HOME="$out/config"
export HOME XDG_DATA_HOME XDG_CACHE_HOME XDG_CONFIG_HOME
cd "$out"
test "$("$godot" --headless --audio-driver Dummy --version)" = '4.6.3.stable.official.7d41c59c4'
"$godot" --headless --audio-driver Dummy --dump-gdextension-interface
cp "$here/careerlease.gdextension" "$here/project.godot" "$here/probe.gd" "$here/entry.gd" .
case "$(uname -s)" in
  Linux) set -- -shared -pthread; library=libcareerlease.so ;;
  Darwin) set -- -dynamiclib; library=libcareerlease.dylib ;;
  *) echo 'Unsupported native qualification host' >&2; exit 2 ;;
esac
cc "$@" -fPIC -std=c11 -pedantic -Wall -Wextra -Werror -O2 -DWIFF_CAREER_LEASE_FIXTURE -isystem "$out" \
  -I "$repo/tools/native/career" "$repo/tools/native/career/godot_lease.c" "$repo/tools/native/career/record_lease.c" \
  "$repo/tools/native/career/recovery_command.c" "$repo/tools/native/career/worker_lifetime.c" \
  -o "$library"
(umask 022; "$godot" --headless --audio-driver Dummy --path "$out" --script res://entry.gd)
