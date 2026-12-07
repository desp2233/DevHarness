#!/usr/bin/env bash
# devharness-vm-restart: request an in-place DevHarness restart without a systemd
# restart. Companion to devharness-vm-supervisor. Safe to run manually; also
# invoked by the agent itself through the /vm:restart slash command.
set -u

RUNTIME_DIR="${DEVHARNESS_RUNTIME_DIR:-/opt/devharness/run}"
MARKER="${RUNTIME_DIR}/restart-requested"
PID_FILE="${RUNTIME_DIR}/devharness.pid"
DELAY="${DEVHARNESS_VM_RESTART_DELAY:-1}"
LOG_FILE="${DEVHARNESS_WORK_DIR:-/opt/devharness/data}/logs/vm-restart.log"

mkdir -p "${RUNTIME_DIR}" "$(dirname "${LOG_FILE}")"

{
    echo "[devharness-vm] restart requested at $(date -Is)"
    [ -n "${DEVHARNESS_VM_RESTART_REASON:-}" ] && echo "[devharness-vm] reason: ${DEVHARNESS_VM_RESTART_REASON}"

    : > "${MARKER}"
    [ "${DELAY}" != "0" ] && sleep "${DELAY}"

    if [ -f "${PID_FILE}" ]; then
        pid="$(cat "${PID_FILE}")"
        if [ -n "${pid}" ] && kill -0 "${pid}" 2>/dev/null; then
            echo "[devharness-vm] stopping DevHarness pid=${pid} (service stays up)"
            kill -TERM "${pid}"
            exit 0
        fi
    fi

    echo "[devharness-vm] pid file missing/stale; signalling supervisor via SIGUSR1"
    systemctl kill --signal=SIGUSR1 devharness.service
} >> "${LOG_FILE}" 2>&1
