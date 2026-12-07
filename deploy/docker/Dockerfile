# DevHarness Server — Dockerfile (with in-place self-restart supervisor)
#
# Build (from the repository root):
#   docker build -f deploy/docker/Dockerfile -t devharness .
#
# Run (server on loopback, safe default, no auth required):
#   docker run -it devharness
#
# Run server exposed to the host network with authentication (via env vars):
#   docker run -p 8080:8080 \
#       -e DEVHARNESS_HOST=0.0.0.0 -e DEVHARNESS_API_KEY=your-secret \
#       devharness
#
# Run server exposed to the host network with authentication (via config file):
#   docker run -p 8080:8080 -v ./config.toml:/root/.config/devharness/config.toml \
#       devharness
#
# NOTE: A non-loopback --host (e.g. 0.0.0.0) requires authentication.
#       Use --api-key, DEVHARNESS_API_KEY env var, or [server.auth] in config.toml.
#       Custom ports via DEVHARNESS_PORT are picked up by the HEALTHCHECK automatically.
#
# The container runs a supervisor that keeps DevHarness as a child process, so
# the agent can restart itself in place (/docker:restart or
# /usr/local/bin/restart-devharness) WITHOUT the container exiting — container
# filesystem state survives, matching the deploy/vm and deploy/k8s designs.

FROM ghcr.io/astral-sh/uv:python3.12-bookworm-slim

ENV PYTHONUNBUFFERED=1 \
    UV_COMPILE_BYTECODE=1 \
    UV_LINK_MODE=copy \
    PATH="/app/.venv/bin:${PATH}"

WORKDIR /app

# Install system dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    ripgrep \
    git \
    curl \
    ca-certificates \
    tini \
    && rm -rf /var/lib/apt/lists/*

# Copy only files needed to install DevHarness. Avoid sending local deployment
# files (for example e2b/env) into the runtime image and keep dependency
# installation cacheable across unrelated repository changes.
COPY pyproject.toml uv.lock README.md ./
COPY src ./src

# Install Python dependencies
RUN uv sync --frozen --no-dev --no-editable

# Install the in-place self-restart supervisor + restart helper
COPY deploy/docker/supervisor.sh /usr/local/bin/devharness-docker-supervisor
COPY deploy/docker/restart-devharness.sh /usr/local/bin/restart-devharness
RUN chmod +x /usr/local/bin/devharness-docker-supervisor /usr/local/bin/restart-devharness

# Create runtime directories
RUN mkdir -p /root/.config/devharness /workspace

WORKDIR /workspace

# Health check — hits the server /api/v1/health endpoint
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
    CMD python -c "import os,urllib.request; urllib.request.urlopen('http://localhost:%s/api/v1/health' % os.environ.get('DEVHARNESS_PORT', '8080'))" || exit 1

EXPOSE 8080

ENTRYPOINT ["/usr/bin/tini", "--", "/usr/local/bin/devharness-docker-supervisor"]
