#!/usr/bin/env bash
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
  echo "Please run with sudo: sudo ./scripts/install-host-udev-rules.sh" >&2
  exit 1
fi

# RealSense ships udev rules in the librealsense2 deb. Install them by
# extracting from the runtime image so we don't depend on host packages.
container_image="${REALSENSE_IMAGE:-ghcr.io/bjoernellens1/realsense-ros2-jazzy:latest}"
tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT

cid="$(docker create "$container_image")"
trap 'docker rm -f "$cid" >/dev/null 2>&1 || true; rm -rf "$tmp_dir"' EXIT

# Newer librealsense2 packages ship a single rules file under
# /lib/udev/rules.d/99-realsense-libusb.rules.
if docker cp "$cid:/lib/udev/rules.d/99-realsense-libusb.rules" "$tmp_dir/99-realsense-libusb.rules" 2>/dev/null; then
  install -m 0644 "$tmp_dir/99-realsense-libusb.rules" /etc/udev/rules.d/99-realsense-libusb.rules
elif docker cp "$cid:/opt/ros/jazzy/lib/librealsense2/99-realsense-libusb.rules" "$tmp_dir/99-realsense-libusb.rules" 2>/dev/null; then
  install -m 0644 "$tmp_dir/99-realsense-libusb.rules" /etc/udev/rules.d/99-realsense-libusb.rules
else
  echo "Could not find 99-realsense-libusb.rules inside the image." >&2
  echo "Install librealsense2 on the host (sudo apt install librealsense2-dkms) instead." >&2
  exit 1
fi

udevadm control --reload-rules
udevadm trigger

echo "Installed RealSense udev rules. Replug the camera if it was already connected."
