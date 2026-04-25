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

## Runtime options (via `.env` or command line)

- `SIM_MODE=headless|gui`
- `ENABLE_WEBSOCKIFY=0|1`
- `ENABLE_RC_SENDER=0|1`
- `AUTO_BUILD_SITL=0|1`

Examples:

```bash
SIM_MODE=headless ENABLE_RC_SENDER=1 docker compose up --build
```

```bash
SIM_MODE=gui ENABLE_WEBSOCKIFY=1 docker compose up --build
```

## Notes

- Default SITL ELF path is `/workspace/obj/main/betaflight_SITL.elf` (mapped from repository root).
- If ELF does not exist, set `AUTO_BUILD_SITL=1`.
- For configurator, connect to `ws://127.0.0.1:6761` when websockify is enabled.
