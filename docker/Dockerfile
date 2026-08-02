# Quartz v5 builder: MEGAcmd + Node + pinned Quartz, used by CronJob/Job to
# download a Mega vault, build static HTML, and publish to a shared volume.
#
#   docker build -t quartz-builder:0.1.0 ./docker
FROM node:24-slim

ARG QUARTZ_REF=v5
ARG TARGETARCH=amd64

ENV DEBIAN_FRONTEND=noninteractive \
    QUARTZ_HOME=/opt/quartz \
    MEGACMD_HOME=/root/.megaCmd

RUN apt-get update && apt-get install -y --no-install-recommends \
      ca-certificates \
      curl \
      git \
      gnupg \
      rsync \
      libc-bin \
    && rm -rf /var/lib/apt/lists/*

# Install MEGAcmd from the official Mega Linux repo (Debian package matching base image).
RUN set -eux; \
    . /etc/os-release; \
    case "${VERSION_ID}" in \
      12*) MEGA_DISTRO="Debian_12" ;; \
      13*) MEGA_DISTRO="Debian_13" ;; \
      *)   MEGA_DISTRO="Debian_12" ;; \
    esac; \
    case "${TARGETARCH}" in \
      amd64|"" ) MEGA_ARCH=amd64 ;; \
      arm64)     MEGA_ARCH=arm64 ;; \
      *) echo "Unsupported arch: ${TARGETARCH}" >&2; exit 1 ;; \
    esac; \
    DEB="megacmd-${MEGA_DISTRO}_${MEGA_ARCH}.deb"; \
    curl -fsSL "https://mega.nz/linux/repo/${MEGA_DISTRO}/${MEGA_ARCH}/${DEB}" -o "/tmp/${DEB}"; \
    apt-get update; \
    apt-get install -y --no-install-recommends "/tmp/${DEB}"; \
    rm -f "/tmp/${DEB}"; \
    rm -rf /var/lib/apt/lists/*; \
    mega-version || mega-cmd --version || true

# Pin Quartz v5 into the image so CronJobs only sync content + rebuild.
RUN git clone --depth 1 --branch "${QUARTZ_REF}" https://github.com/jackyzha0/quartz.git "${QUARTZ_HOME}"

WORKDIR ${QUARTZ_HOME}

COPY quartz.config.default.yaml ${QUARTZ_HOME}/quartz.config.yaml

RUN npm ci \
 && npx quartz plugin install --from-config \
 && mkdir -p /workdir /site/current /site/.next \
 && rm -rf /root/.npm /tmp/*

COPY sync-and-build.sh /usr/local/bin/sync-and-build.sh
RUN chmod +x /usr/local/bin/sync-and-build.sh

VOLUME ["/site"]

ENTRYPOINT ["/usr/local/bin/sync-and-build.sh"]
