FROM python:3.11-slim

WORKDIR /app

# worker.py prints diagnostics to stdout; without this Python block-buffers
# them into an 8KB pipe buffer and `docker compose logs lab-manager` stays empty
ENV PYTHONUNBUFFERED=1

RUN apt-get update && apt-get install -y \
    docker.io docker-compose curl \
    && rm -rf /var/lib/apt/lists/*

# kind starts the CKA clusters (labrt.py). Same version as labs/kubernetes/versions.env,
# which is outside this build context; test_worker.py fails when they differ.
ARG KIND_VERSION=v0.33.0
RUN set -eu; f=kind-linux-$(dpkg --print-architecture); cd /tmp; \
    curl -fsSLO https://github.com/kubernetes-sigs/kind/releases/download/$KIND_VERSION/$f; \
    curl -fsSL https://github.com/kubernetes-sigs/kind/releases/download/$KIND_VERSION/$f.sha256sum | sha256sum -c; \
    install -m755 $f /usr/local/bin/kind; rm $f

COPY lab-manager/requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Entrypoint resolves the auto-generated secrets, then runs the CMD
COPY backend/docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
RUN chmod +x /usr/local/bin/docker-entrypoint.sh

# Copy required shared backend files
COPY backend/database.py .
COPY backend/models.py .
COPY backend/settings_service.py .
COPY lab-manager/worker.py .
COPY lab-manager/api.py .
COPY lab-manager/labrt.py .
# Sudoers file (full passwordless sudo) copied into Linux and weekly lab containers
COPY lab-manager/sudoers-lab-student .


CMD ["python", "worker.py"]
ENTRYPOINT ["docker-entrypoint.sh"]
