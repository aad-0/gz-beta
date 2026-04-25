#!/usr/bin/env bash
set -euo pipefail

log() {
    echo "[sim-entrypoint] $*"
}

SIM_ROOT="${SIM_ROOT:-/workspace/sim}"
BF_ROOT="${BF_ROOT:-/workspace}"
AEROLOOP_HOME="${AEROLOOP_HOME:-${SIM_ROOT}/aeroloop_gazebo}"
BF_ELF="${BF_ELF:-${BF_ROOT}/obj/main/betaflight_SITL.elf}"
WORLD_FILE="${WORLD_FILE:-betaloop_iris_betaflight_demo_harmonic.sdf}"
SIM_MODE="${SIM_MODE:-headless}"
ENABLE_WEBSOCKIFY="${ENABLE_WEBSOCKIFY:-1}"
ENABLE_RC_SENDER="${ENABLE_RC_SENDER:-0}"
AUTO_BUILD_SITL="${AUTO_BUILD_SITL:-0}"

if [[ "${AUTO_BUILD_SITL}" == "1" && ! -x "${BF_ELF}" ]]; then
    log "SITL binary not found at ${BF_ELF}; building TARGET=SITL"
    make -C "${BF_ROOT}" clean
    make -C "${BF_ROOT}" TARGET=SITL EXTRA_FLAGS="-DENABLE_FLIGHT_PLANNING=1"
fi

if [[ ! -x "${BF_ELF}" ]]; then
    log "Missing executable SITL ELF at ${BF_ELF}"
    log "Set BF_ELF correctly or enable AUTO_BUILD_SITL=1"
    exit 1
fi

if [[ ! -d "${AEROLOOP_HOME}" ]]; then
    log "Aeroloop Gazebo assets path not found: ${AEROLOOP_HOME}"
    exit 1
fi

export SDF_PATH="${AEROLOOP_HOME}/models:${SDF_PATH:-}"
export GZ_SIM_RESOURCE_PATH="${AEROLOOP_HOME}/worlds:${GZ_SIM_RESOURCE_PATH:-}"
export GZ_SIM_SYSTEM_PLUGIN_PATH="${AEROLOOP_HOME}/plugins/build:${GZ_SIM_SYSTEM_PLUGIN_PATH:-}"

log "Launching Betaflight SITL"
"${BF_ELF}" &
SITL_PID=$!

sleep 1

if [[ "${SIM_MODE}" == "gui" ]]; then
    log "Launching Gazebo GUI with world ${WORLD_FILE}"
    gz sim -r "${AEROLOOP_HOME}/worlds/${WORLD_FILE}" &
else
    log "Launching Gazebo headless with world ${WORLD_FILE}"
    gz sim -s -r "${AEROLOOP_HOME}/worlds/${WORLD_FILE}" &
fi
GZ_PID=$!

if [[ "${ENABLE_WEBSOCKIFY}" == "1" ]]; then
    log "Starting websockify ws://127.0.0.1:6761 -> tcp://127.0.0.1:5761"
    websockify 127.0.0.1:6761 127.0.0.1:5761 &
    WS_PID=$!
else
    WS_PID=""
fi

if [[ "${ENABLE_RC_SENDER}" == "1" ]]; then
    log "Starting RC sender example script"
    python3 "${SIM_ROOT}/scripts/send_rc.py" &
    RC_PID=$!
else
    RC_PID=""
fi

cleanup() {
    log "Stopping processes..."
    kill "${SITL_PID}" 2>/dev/null || true
    kill "${GZ_PID}" 2>/dev/null || true
    if [[ -n "${WS_PID}" ]]; then kill "${WS_PID}" 2>/dev/null || true; fi
    if [[ -n "${RC_PID}" ]]; then kill "${RC_PID}" 2>/dev/null || true; fi
}
trap cleanup EXIT INT TERM

wait -n "${SITL_PID}" "${GZ_PID}"
log "Core process exited; shutting down"
