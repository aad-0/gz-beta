#!/usr/bin/env bash
set -euo pipefail

log() {
    echo "[sim-entrypoint] $*"
}

SIM_ROOT="${SIM_ROOT:-/workspace/sim}"
BF_ROOT="${BF_ROOT:-/workspace/firmware/betaflight}"
AEROLOOP_HOME="${AEROLOOP_HOME:-${SIM_ROOT}/aeroloop_gazebo}"
BF_ELF="${BF_ELF:-/workspace/firmware/betaflight/obj/main/betaflight_SITL.elf}"
WORLD_FILE="${WORLD_FILE:-betaloop_iris_betaflight_demo_harmonic.sdf}"
SIM_MODE="${SIM_MODE:-headless}"
ENABLE_WEBSOCKIFY="${ENABLE_WEBSOCKIFY:-1}"
ENABLE_RC_SENDER="${ENABLE_RC_SENDER:-0}"
AUTO_BUILD_SITL="${AUTO_BUILD_SITL:-1}"
FORCE_CLEAN_SITL="${FORCE_CLEAN_SITL:-0}"
AUTO_BUILD_GZ_PLUGIN="${AUTO_BUILD_GZ_PLUGIN:-1}"
GZ_PLUGIN_SO="${AEROLOOP_HOME}/plugins/build/libBetaflightPlugin.so"

if [[ ! -f "${BF_ROOT}/Makefile" ]]; then
    log "Missing ${BF_ROOT}/Makefile"
    log "The firmware checkout looks incomplete. Ensure submodule is fully populated."
    log "Expected path: ${BF_ROOT}"
    exit 1
fi

# if [[ "${AUTO_BUILD_SITL}" == "1" && ! -x "${BF_ELF}" ]]; then
if [[ "${AUTO_BUILD_SITL}" == "1" ]]; then
    log "SITL binary not found at ${BF_ELF}; building TARGET=SITL"
    make -C "${BF_ROOT}" clean
    make -C "${BF_ROOT}" TARGET=SITL EXTRA_FLAGS="-D ENABLE_FLIGHT_PLANNING=1 -D USE_ARMING_FLAG_BYPASS -D USE_ARMING_FLAG_BYPASS -D DDISABLE_ARMING_SAFETY"
fi

if [[ ! -x "${BF_ELF}" ]]; then
    log "Missing executable SITL ELF at ${BF_ELF}"
    log "Set BF_ELF correctly and verify BF_ROOT=${BF_ROOT}"
    exit 1
fi

if [[ ! -d "${AEROLOOP_HOME}" ]]; then
    log "Aeroloop Gazebo assets path not found: ${AEROLOOP_HOME}"
    exit 1
fi

if [[ "${AUTO_BUILD_GZ_PLUGIN}" == "1" ]]; then
    if [[ ! -f "${GZ_PLUGIN_SO}" ]]; then
        log "Building Betaflight Gazebo plugin (missing ${GZ_PLUGIN_SO})"
    else
        log "Rebuilding Betaflight Gazebo plugin (AUTO_BUILD_GZ_PLUGIN=1)"
    fi
    "${AEROLOOP_HOME}/build_plugin.sh"
fi

if [[ ! -f "${GZ_PLUGIN_SO}" ]]; then
    log "Missing Gazebo plugin shared library: ${GZ_PLUGIN_SO}"
    log "Set AUTO_BUILD_GZ_PLUGIN=1 or build manually with ${AEROLOOP_HOME}/build_plugin.sh"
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
    log "GUI mode selected (DISPLAY=${DISPLAY:-unset})"
    log "If GUI fails with X11 authorization errors, run on host:"
    log "  xhost +local:"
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
