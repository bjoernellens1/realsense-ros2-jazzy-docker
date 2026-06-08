# syntax=docker/dockerfile:1.7

ARG ROS_DISTRO=jazzy
ARG BASE_IMAGE=ros:${ROS_DISTRO}-ros-base

FROM ${BASE_IMAGE} AS builder
SHELL ["/bin/bash", "-o", "pipefail", "-c"]

ARG ROS_DISTRO
ENV DEBIAN_FRONTEND=noninteractive \
    ROS_DISTRO=${ROS_DISTRO} \
    ROS_WS=/opt/realsense_ws

# Build-only dependencies. Optional REALSENSE_SRC build path compiles the
# upstream wrapper from source (rarely needed on Jazzy; apt packages exist).
ARG REALSENSE_SRC=
RUN if [ -n "${REALSENSE_SRC}" ]; then \
      apt-get update && apt-get install -y --no-install-recommends \
        build-essential \
        ca-certificates \
        cmake \
        git \
        libssl-dev \
        nlohmann-json3-dev \
        python3-colcon-common-extensions \
        python3-rosdep \
        python3-vcstool \
        ros-${ROS_DISTRO}-ament-cmake \
        ros-${ROS_DISTRO}-librealsense2-dev \
        ros-${ROS_DISTRO}-librealsense2-utils \
      && rm -rf /var/lib/apt/lists/* \
      && mkdir -p ${ROS_WS}/src \
      && git clone --depth 1 --branch "${REALSENSE_SRC}" https://github.com/realsenseai/realsense-ros.git ${ROS_WS}/src/realsense-ros \
      && cd ${ROS_WS} \
      && source /opt/ros/${ROS_DISTRO}/setup.bash \
      && colcon build --merge-install --event-handlers console_direct+ --cmake-args -DCMAKE_BUILD_TYPE=Release; \
    fi

FROM ${BASE_IMAGE} AS runtime
SHELL ["/bin/bash", "-o", "pipefail", "-c"]

ARG ROS_DISTRO
LABEL org.opencontainers.image.title="realsense-ros2-jazzy-docker" \
      org.opencontainers.image.description="Minimal ROS 2 Jazzy container for the realsense2_camera driver and description" \
      org.opencontainers.image.source="https://github.com/bjoernellens1/realsense-ros2-jazzy-docker" \
      org.opencontainers.image.licenses="Apache-2.0"

ENV DEBIAN_FRONTEND=noninteractive \
    ROS_DISTRO=${ROS_DISTRO} \
    RMW_IMPLEMENTATION=rmw_fastrtps_cpp \
    RCUTILS_COLORIZED_OUTPUT=1 \
    PYTHONUNBUFFERED=1

# Runtime dependencies for realsense2_camera, the SDK, USB access, udev,
# and the optional GUI/RViz path.
RUN apt-get update && apt-get install -y --no-install-recommends \
      bash-completion \
      ca-certificates \
      libgl1 \
      libgl1-mesa-dri \
      libglx-mesa0 \
      libegl-mesa0 \
      libegl1 \
      libgles2 \
      libglvnd0 \
      libgbm1 \
      libssl3 \
      libusb-1.0-0 \
      mesa-utils \
      mesa-utils-bin \
      ros-${ROS_DISTRO}-backward-ros \
      ros-${ROS_DISTRO}-camera-info-manager \
      ros-${ROS_DISTRO}-compressed-image-transport \
      ros-${ROS_DISTRO}-diagnostic-msgs \
      ros-${ROS_DISTRO}-diagnostic-updater \
      ros-${ROS_DISTRO}-image-publisher \
      ros-${ROS_DISTRO}-image-transport \
      ros-${ROS_DISTRO}-image-transport-plugins \
      ros-${ROS_DISTRO}-librealsense2 \
      ros-${ROS_DISTRO}-librealsense2-utils \
      ros-${ROS_DISTRO}-realsense2-camera \
      ros-${ROS_DISTRO}-realsense2-camera-msgs \
      ros-${ROS_DISTRO}-realsense2-description \
      ros-${ROS_DISTRO}-statistics-msgs \
      ros-${ROS_DISTRO}-xacro \
      udev \
    && rm -rf /var/lib/apt/lists/*

# If a source build was performed in the builder stage, copy it in.
ARG ROS_WS=/opt/realsense_ws
COPY --from=builder ${ROS_WS}/install ${ROS_WS}/install

COPY docker/entrypoint.sh /ros_entrypoint.sh
COPY scripts/*.sh /usr/local/bin/
RUN chmod +x /ros_entrypoint.sh /usr/local/bin/*.sh

WORKDIR /workspaces/realsense
ENTRYPOINT ["/ros_entrypoint.sh"]
CMD ["ros2", "launch", "realsense2_camera", "rs_launch.py"]
