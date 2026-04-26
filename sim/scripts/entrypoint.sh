#!/usr/bin/env bash
set -euo pipefail

log() {
    echo "[sim-debug-entrypoint] $*"
}

SIM_ROOT="${SIM_ROOT:-/workspace/sim}"
BF_ROOT="${BF_ROOT:-/workspace/firmware/betaflight}"
AEROLOOP_HOME="${AEROLOOP_HOME:-${SIM_ROOT}/aeroloop_gazebo}"
BF_ELF="${BF_ELF:-/workspace/firmware/betaflight/obj/main/betaflight_SITL.elf}"
WORLD_FILE="${WORLD_FILE:-betaloop_iris_betaflight_demo_harmonic.sdf}"
SIM_MODE="${SIM_MODE:-headless}"

log "Debug shell mode enabled. Auto-start is disabled."
log "Use /workspace/sim/scripts/entrypoint_sim.sh to run full sim startup."
log "Key environment:"
log "  SIM_MODE=${SIM_MODE}"
log "  DISPLAY=${DISPLAY:-unset}"
log "  BF_ROOT=${BF_ROOT}"
log "  BF_ELF=${BF_ELF}"
log "  AEROLOOP_HOME=${AEROLOOP_HOME}"
log "  WORLD_FILE=${WORLD_FILE}"

if [[ -x "${BF_ELF}" ]]; then
    log "SITL binary found: ${BF_ELF}"
else
    log "SITL binary missing or not executable: ${BF_ELF}"
fi

if [[ -f "${AEROLOOP_HOME}/plugins/build/libBetaflightPlugin.so" ]]; then
    log "Gazebo plugin found."
else
    log "Gazebo plugin missing: ${AEROLOOP_HOME}/plugins/build/libBetaflightPlugin.so"
fi

log "Helpful debug commands:"
log "  ss -u -lpn | rg '9002|9003|9004'"
log "  ss -t -lpn | rg '5761|6761'"
log "  ${BF_ELF}"
log "  gz sim -r ${AEROLOOP_HOME}/worlds/${WORLD_FILE}"
log "  websockify 127.0.0.1:6761 127.0.0.1:5761"
log "Dropping into interactive shell..."

exec /bin/bash
