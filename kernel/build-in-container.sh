#!/bin/sh
# Runs inside the kernel toolchain container.
#   /src  named volume holding the Linux tree + build objects (persists)
#   /cfg  Kconfig fragments (baked into the image)
#   /out  kernel + final .config are copied here
#
#   ARCH=arm64   uncompressed Image for Virtualization.framework (and KVM)
#   ARCH=x86_64  ELF vmlinux for libkrun/KVM (virtio-mmio, PVH)
set -eu

REPO="${LINUX_REPO:-https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git}"
REF="${LINUX_REF:-master}"
ARCH="${ARCH:-arm64}"
SRC=/src/linux

case "$ARCH" in
  arm64)
    FRAGS="/cfg/config-go-arm64.txt /cfg/config-vz-arm64.txt /cfg/config-fragment /cfg/config-containerd.txt"
    TARGET=Image
    BUILT=arch/arm64/boot/Image
    OUT_KERNEL=Image
    OUT_CONFIG=kernel.config
    GNU_ARCH=aarch64
    ;;
  x86_64)
    # config-go-arm64.txt holds the arch-neutral Go/initramfs baseline.
    FRAGS="/cfg/config-go-arm64.txt /cfg/config-kvm-x86_64.txt /cfg/config-fragment /cfg/config-containerd.txt"
    TARGET=vmlinux
    BUILT=vmlinux
    OUT_KERNEL=vmlinux-x86_64
    OUT_CONFIG=kernel-x86_64.config
    GNU_ARCH=x86_64
    ;;
  *)
    echo "unsupported ARCH=$ARCH (expected arm64 or x86_64)" >&2
    exit 1
    ;;
esac

# Cross-compile when the container runs on the other architecture.
if [ -z "${CROSS_COMPILE:-}" ] && [ "$(uname -m)" != "$GNU_ARCH" ]; then
  CROSS_COMPILE="${GNU_ARCH}-linux-gnu-"
fi
export ARCH CROSS_COMPILE="${CROSS_COMPILE:-}"

# (Re)clone when the tree is missing or LINUX_REF changed.
if [ ! -d "$SRC/.git" ] || [ "$(cat /src/.ref 2>/dev/null)" != "$REPO@$REF" ]; then
  rm -rf "$SRC"
  git clone --depth 1 --branch "$REF" "$REPO" "$SRC"
  echo "$REPO@$REF" > /src/.ref
fi
cd "$SRC"

# Start from tinyconfig (everything off), layer the fragments on top.
make tinyconfig
./scripts/kconfig/merge_config.sh -m .config $FRAGS
make olddefconfig

# Kconfig silently drops options whose dependencies aren't met or that no
# longer exist. Surface those instead of discovering them at boot.
grep -hE '^CONFIG_[A-Za-z0-9_]+=y$' $FRAGS | sort -u > /tmp/want
grep -E '=y$' .config | sort -u > /tmp/have
comm -23 /tmp/want /tmp/have > /tmp/missing
if [ -s /tmp/missing ]; then
  echo "=================================================================="
  echo "WARNING: requested options NOT set in final .config"
  echo "(unmet dependency, or symbol removed in this kernel version):"
  sed 's/^/  /' /tmp/missing
  echo "=================================================================="
fi

make -j"${JOBS:-$(nproc)}" "$TARGET"

cp -f "$BUILT" "/out/$OUT_KERNEL"
cp -f .config "/out/$OUT_CONFIG"
ls -lh "/out/$OUT_KERNEL"
