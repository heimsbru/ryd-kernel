# Toolchain-only image for building the guest kernels (arm64 Image, x86_64
# vmlinux). The Linux source tree lives in a named volume (see
# scripts/build-kernel.sh), so config changes recompile only what changed
# instead of the whole kernel.
FROM docker.io/library/debian:bookworm-slim
# The cross compiler for the other architecture lets one host build both.
RUN case "$(dpkg --print-architecture)" in \
      arm64) cross=gcc-x86-64-linux-gnu ;; \
      amd64) cross=gcc-aarch64-linux-gnu ;; \
      *) cross= ;; \
    esac \
    && apt-get update && apt-get install -y --no-install-recommends \
    bc \
    bison \
    build-essential \
    ca-certificates \
    cpio \
    flex \
    git \
    libelf-dev \
    libssl-dev \
    rsync \
    $cross \
    && rm -rf /var/lib/apt/lists/*

# Config fragments are baked in (cheap layer) because Podman Machine on macOS
# can only bind-mount paths under $HOME, and the repo may live elsewhere.
COPY config-go-arm64.txt config-vz-arm64.txt config-kvm-x86_64.txt config-fragment config-containerd.txt /cfg/
COPY build-in-container.sh /usr/local/bin/build-kernel
RUN chmod +x /usr/local/bin/build-kernel

VOLUME ["/src", "/out"]
ENTRYPOINT ["/usr/local/bin/build-kernel"]
