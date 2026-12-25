FROM debian:bookworm-slim

ENV DEBIAN_FRONTEND=noninteractive \
    LC_ALL=C \
    TZ=UTC

RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    gcc-aarch64-linux-gnu \
    binutils-aarch64-linux-gnu \
    libc6-dev-arm64-cross \
    make \
    bc \
    bison \
    flex \
    libssl-dev \
    libelf-dev \
    libncurses-dev \
    pkg-config \
    kmod \
    cpio \
    xz-utils \
    zstd \
    rsync \
    git \
    curl \
    ca-certificates \
    dpkg-dev \
    file \
    python3 \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /work
