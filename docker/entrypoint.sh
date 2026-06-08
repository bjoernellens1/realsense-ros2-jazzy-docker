#!/usr/bin/env bash
set -eo pipefail

source "/opt/ros/${ROS_DISTRO:-jazzy}/setup.bash"
if [ -f "/opt/realsense_ws/install/setup.bash" ]; then
  source "/opt/realsense_ws/install/setup.bash"
fi

exec "$@"
