#!/usr/bin/env bash
# shellcheck shell=bash
# Resolve ryd-kernel repository root (directory containing guest/boot.sh).
if [[ -n "${RYD_KERNEL_ROOT:-}" && -f "${RYD_KERNEL_ROOT}/guest/boot.sh" ]]; then
  echo "${RYD_KERNEL_ROOT}"
  exit 0
fi
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if git -C "${root}" rev-parse --show-toplevel &>/dev/null; then
  root="$(git -C "${root}" rev-parse --show-toplevel)"
fi
if [[ ! -f "${root}/guest/boot.sh" ]]; then
  echo "ryd-kernel-root: cannot find repo root (missing guest/boot.sh); set RYD_KERNEL_ROOT" >&2
  exit 1
fi
echo "${root}"
