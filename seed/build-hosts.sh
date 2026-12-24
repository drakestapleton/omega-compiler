#!/bin/sh
# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Drake Stapleton <drake@aienos.com>
# build-hosts.sh -- Cold-bootstrap seed/out/omc on Linux AArch64 (if needed)
# and cross-compile standalone x86-64 Linux and Apple Silicon macOS binaries.
set -eu

R=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
cd "$R"

if [ ! -x seed/out/omc ]; then
  sh seed/omega-from-seed.sh
fi

mkdir -p build seed/out

seed/out/omc < seed/omc/uni/omc_compose.om > build/omc_compose
chmod 755 build/omc_compose

build/omc_compose --target x86linux --out build/omc_x86.om
seed/out/omc < build/omc_x86.om > seed/out/omc-x86_64
chmod 755 seed/out/omc-x86_64

build/omc_compose --target a64macos --out build/omc_macos.om
seed/out/omc < build/omc_macos.om > seed/out/omc-macos
chmod 755 seed/out/omc-macos

sha256sum seed/out/omc seed/out/omc-x86_64 seed/out/omc-macos
ls -la seed/out/omc seed/out/omc-x86_64 seed/out/omc-macos
