#!/usr/bin/env sh
# restart-devharness: request an in-place DevHarness restart without stopping the
# Docker container. Companion to devharness-docker-supervisor. Safe to run
# manually; also invoked by the agent itself through the /docker:restart
# slash command.
set -eu

DELAY_SECONDS="${DEVHARNESS_DOCKER_RESTART_DELAY:-1}"
LOG_DIR="${DEVHARNESS_LOG_DIR:-${DEVHARNESS_WORK_DIR:-/workspace}/logs}"
LOG_FILE="${LOG_DIR}/devharness-restart.log"
MARKER="${DEVHARNESS_DOCKER_RESTART_MARKER:-/tmp/devharness-restart-requested}"
PID_FILE="${DEVHARNESS_DOCKER_PID_FILE:-/tmp/devharness-server.pid}"

mkdir -p "${LOG_DIR}"

{
    echo "[devharness-docker] restart requested at $(date -Is)"
    if [ -n "${DEVHARNESS_DOCKER_RESTART_REASON:-}" ]; then
        echo "[devharness-docker] reason: ${DEVHARNESS_DOCKER_RESTART_REASON}"
    fi

    touch "${MARKER}"

    if [ "${DELAY_SECONDS}" != "0" ]; then
        sleep "${DELAY_SECONDS}"
    fi

    if [ -f "${PID_FILE}" ]; then
        DEVHARNESS_PID="$(cat "${PID_FILE}")"
        if [ -n "${DEVHARNESS_PID}" ] && kill -0 "${DEVHARNESS_PID}" 2>/dev/null; then
            echo "[devharness-docker] stopping DevHarness pid=${DEVHARNESS_PID} (container stays up)"
            kill -TERM "${DEVHARNESS_PID}"
            exit 0
        fi
    fi

    # No procps (pkill) in the slim image, so scan /proc as a fallback.
    echo "[devharness-docker] pid file missing or stale; falling back to /proc scan"
    for proc in /proc/[0-9]*; do
        pid="${proc#/proc/}"
        if [ "${pid}" = "$$" ]; then
            continue
        fi
        if tr '\0' ' ' < "${proc}/cmdline" 2>/dev/null | grep -q 'devharness serve'; then
            echo "[devharness-docker] stopping pid=${pid} (container stays up)"
            kill -TERM "${pid}" 2>/dev/null || true
        fi
    done
} >> "${LOG_FILE}" 2>&1
