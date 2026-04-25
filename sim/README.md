# Betaflight SITL Docker Simulation

This directory provides an Ubuntu 22.04 Docker setup for Betaflight SITL + Gazebo Harmonic.

## Files

- `Dockerfile`: Jammy image with Gazebo Harmonic and dependencies.
- `docker-compose.yml`: Environment-driven startup.
- `scripts/entrypoint.sh`: Starts SITL, Gazebo, optional websockify and RC sender.
- `scripts/send_rc.py`: Example RC packet sender to UDP port `9004`.

## Quick start

1. Copy env template:

   ```bash
   cp .env.example .env
   ```

2. Build and run:

   ```bash
   docker compose up --build
   ```

## GUI mode on Linux (X11)

When using `SIM_MODE=gui`, allow local root (container user) to access your X server:

```bash
xhost +local:
```

Then run:

```bash
SIM_MODE=gui docker compose up --build
```

Optional cleanup after stopping the container:

```bash
xhost -local:
```

## Runtime options (via `.env` or command line)

- `SIM_MODE=headless|gui`
- `ENABLE_WEBSOCKIFY=0|1`
- `ENABLE_RC_SENDER=0|1`
- `AUTO_BUILD_SITL=0|1`
- `FORCE_CLEAN_SITL=0|1`
- `AUTO_BUILD_GZ_PLUGIN=0|1`

Examples:

```bash
SIM_MODE=headless ENABLE_RC_SENDER=1 docker compose up --build
```

```bash
SIM_MODE=gui ENABLE_WEBSOCKIFY=1 docker compose up --build
```

## Notes

- Default SITL ELF path is `/workspace/firmware/betaflight/obj/main/betaflight_SITL.elf`.
- Default behavior builds SITL inside container (`AUTO_BUILD_SITL=1`) to avoid host/container glibc mismatch.
- Default behavior also builds `libBetaflightPlugin.so` inside container (`AUTO_BUILD_GZ_PLUGIN=1`) so Gazebo can load `BetaflightPlugin`.
- For configurator, connect to `ws://127.0.0.1:6761` when websockify is enabled.
