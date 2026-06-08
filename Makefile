IMAGE ?= ghcr.io/bjoernellens1/realsense-ros2-jazzy:latest
COMPOSE ?= docker compose

.PHONY: build pull run list info topics shell record udev clean

build:
	REALSENSE_IMAGE=$(IMAGE) $(COMPOSE) build

pull:
	docker pull $(IMAGE)

run:
	REALSENSE_IMAGE=$(IMAGE) $(COMPOSE) up rs-launch

run-pointcloud:
	REALSENSE_IMAGE=$(IMAGE) $(COMPOSE) up rs-pointcloud

list:
	REALSENSE_IMAGE=$(IMAGE) $(COMPOSE) --profile tools run --rm list-devices

info:
	REALSENSE_IMAGE=$(IMAGE) $(COMPOSE) --profile tools run --rm info

topics:
	REALSENSE_IMAGE=$(IMAGE) $(COMPOSE) --profile tools run --rm topics

shell:
	REALSENSE_IMAGE=$(IMAGE) $(COMPOSE) --profile dev run --rm shell

record:
	REALSENSE_IMAGE=$(IMAGE) $(COMPOSE) --profile record run --rm bag-record-rgbd

udev:
	sudo cp /etc/udev/rules.d/99-realsense-libusb.rules /etc/udev/rules.d/ 2>/dev/null || true
	@echo "No host udev rules bundled; see README 'Host USB permissions' for installer."

clean:
	$(COMPOSE) down --remove-orphans
