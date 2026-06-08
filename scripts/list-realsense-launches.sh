#!/usr/bin/env bash
set -euo pipefail
pkg_dir="$(ros2 pkg prefix realsense2_camera)/share/realsense2_camera/launch"
find "$pkg_dir" -maxdepth 1 -type f -name '*.py' -printf '%f\n' | sort
