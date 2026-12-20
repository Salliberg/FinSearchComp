# Local-only agent base: the task image plus Claude Code, so Harbor skips
# the per-trial install. Not part of the adapter; do not submit.
FROM python:3.12-slim
RUN apt-get update && apt-get install -y --no-install-recommends curl bash ca-certificates procps \
    && rm -rf /var/lib/apt/lists/*
RUN curl -fsSL https://downloads.claude.ai/claude-code-releases/bootstrap.sh | bash \
    && echo 'export PATH="$HOME/.local/bin:$PATH"' >> /root/.bashrc
ENV PATH="/root/.local/bin:${PATH}"
RUN claude --version
WORKDIR /app
