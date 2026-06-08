# realsense-ros2-jazzy-docker

Containerized `realsense2_camera` ROS 2 Jazzy setup, structured as a sibling of
[`orbbec-ros2-jazzy-docker`](https://github.com/bjoernellens1/orbbec-ros2-jazzy-docker).

The runtime image installs the upstream ROS 2 Jazzy base image plus the
official apt packages for `librealsense2` and `realsense2_camera`. An optional
`REALSENSE_SRC` build arg compiles the wrapper from source if you need a
wrapper version newer than what Jazzy's apt index carries.

## What this repo gives you

- Minimal runtime image based on `ros:jazzy-ros-base`
- `realsense2_camera`, `realsense2_camera_msgs`, `realsense2_description` and
  `librealsense2` installed from apt (no source build required by default)
- `docker compose` services for:
  - default `rs_launch.py`
  - pointcloud + aligned-depth preset
  - device listing (`rs-enumerate-devices -s`)
  - full device info (`rs-enumerate-devices`)
  - topic inspection
  - RGB-D bag recording
  - interactive shell
  - optional RViz GUI (X11 passthrough)
- GitHub Actions build pipeline publishing to GHCR
- Host udev helper for USB permissions

## Upstream used

This project uses the Jazzy packages from the ROS index:

```text
ros-jazzy-librealsense2
ros-jazzy-librealsense2-utils
ros-jazzy-realsense2-camera
ros-jazzy-realsense2-camera-msgs
ros-jazzy-realsense2-description
```

Upstream source: <https://github.com/realsenseai/realsense-ros> (branch
`ros2-master`). Set `REALSENSE_SRC=ros2-master` (or any tag/branch) at build
time to compile the wrapper from source instead of using the apt package.

## Quick start

```bash
git clone https://github.com/bjoernellens1/realsense-ros2-jazzy-docker.git
cd realsense-ros2-jazzy-docker
cp .env.example .env
make build
```

Install host udev rules (extracts the rules file from the published image so
the host doesn't need its own `librealsense2` install):

```bash
make udev
```

Unplug and reconnect the camera after installing udev rules.

List connected RealSense devices:

```bash
make list
```

Run the default launcher:

```bash
make run
```

In another terminal on the same ROS domain:

```bash
ros2 topic list
ros2 topic hz /camera/camera/depth/image_rect_raw
ros2 service call /camera/camera/device_info realsense2_camera_msgs/srv/DeviceInfo '{}'
```

## Compose tasks

### Default launcher

```bash
docker compose up rs-launch
```

Equivalent command inside the container:

```bash
ros2 launch realsense2_camera rs_launch.py
```

### Pointcloud + aligned depth

```bash
docker compose up rs-pointcloud
```

Uses launch arguments that are useful for downstream 3D pipelines:

```bash
depth_module.depth_profile:=640x480x30 \
rgb_camera.color_profile:=640x480x30 \
pointcloud.enable:=true \
align_depth.enable:=true
```

### Device discovery

```bash
docker compose --profile tools run --rm list-devices
```

### Full device info

```bash
docker compose --profile tools run --rm info
```

### Topic inspection

```bash
docker compose --profile tools run --rm topics
```

### Record RGB-D topics

```bash
docker compose --profile record run --rm bag-record-rgbd
```

Bags are written to `./bags` on the host.

### Development shell

```bash
docker compose --profile dev run --rm shell
```

Inside:

```bash
list-realsense-launches.sh
ros2 pkg list | grep realsense
```

## Hardware access notes

The compose file intentionally uses:

```yaml
network_mode: host
ipc: host
privileged: true
devices:
  - /dev/bus/usb:/dev/bus/usb
volumes:
  - /dev:/dev
```

For a lab/research machine this is the least painful and most reliable USB
camera setup. If you later deploy on a robot with stricter security
requirements, reduce this to the exact `/dev/bus/usb/...` device nodes and the
necessary groups after confirming stable enumeration.

## Host USB permissions

`make udev` extracts `99-realsense-libusb.rules` from the published image
(the rule that ships with the `librealsense2` deb) and installs it to
`/etc/udev/rules.d/`. As a fallback, install `librealsense2` on the host
directly; the deb ships the same rules file under `/lib/udev/rules.d/`.

## ROS networking

Set the domain in `.env`:

```bash
ROS_DOMAIN_ID=42
```

For large image streams over Fast DDS, the compose default also sets:

```bash
FASTDDS_BUILTIN_TRANSPORTS=LARGE_DATA
```

## CI/CD

The workflow in `.github/workflows/docker-build.yml` builds the image on
every push and PR. On pushes to `main` and tags, it pushes:

```text
ghcr.io/bjoernellens1/realsense-ros2-jazzy:latest
ghcr.io/bjoernellens1/realsense-ros2-jazzy:<branch/tag/sha>
```

Make the GitHub package public from the repository/package settings if you
want other machines to pull without authentication.

## Recommended first validation

```bash
make build
make udev
make list
make run
```

Then verify topics:

```bash
ros2 topic hz /camera/camera/depth/image_rect_raw
ros2 topic hz /camera/camera/color/image_raw
ros2 service call /camera/camera/device_info realsense2_camera_msgs/srv/DeviceInfo '{}'
```

## Known practical issues

- If the camera is visible only with `sudo`, the host udev rules are missing
  or the camera needs to be replugged.
- If the apt `realsense2_camera` lags behind upstream and you need the latest
  wrapper, set `REALSENSE_SRC=ros2-master` (or a tag) and rebuild.
- If another ROS graph cannot see topics, check `ROS_DOMAIN_ID`, firewall
  rules, and DDS configuration.
- For production robots, consider replacing `privileged: true` with narrower
  device permissions once the setup is stable.
