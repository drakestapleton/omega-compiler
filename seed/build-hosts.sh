#!/bin/sh
# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Drake Stapleton <drake@aienos.com>
# build-hosts.sh -- Cold-bootstrap the native Linux compiler (AArch64 or x86-64)
# if needed, and cross-compile the other two standalone host binaries.
set -eu

# No trusted source-to-artifact validator exists yet. Stop before using any
# installed compiler, opening outputs or invoking an earlier bootstrap rung.
echo 'E_SEMANTICS_UNPROVEN: build and release require checked translation proofs' >&2
exit 78

HOST="$(uname -s)-$(uname -m)"
R=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
cd "$R"

mkdir -p build seed/out

case "$HOST" in
  Linux-aarch64)
    if [ ! -x seed/out/omc ]; then
      sh seed/omega-from-seed.sh
    fi
    seed/out/omc < seed/omc/uni/omc_compose.om > build/omc_compose
    chmod 755 build/omc_compose

    build/omc_compose --target x86linux --out build/omc_x86.om
    seed/out/omc < build/omc_x86.om > seed/out/omc-x86_64
    chmod 755 seed/out/omc-x86_64

    build/omc_compose --target a64macos --out build/omc_macos.om
    seed/out/omc < build/omc_macos.om > seed/out/omc-macos
    chmod 755 seed/out/omc-macos
    ;;
  Linux-x86_64)
    if [ ! -x seed/out/omc-x86_64 ]; then
      sh seed/omega-from-seed.sh
    fi
    { printf 'target x86linux\n'; cat seed/omc/uni/omc_compose.om; } | seed/out/omc-x86_64 > build/omc_compose
    chmod 755 build/omc_compose

    build/omc_compose --target a64linux --out build/omc_a64.om
    seed/out/omc-x86_64 < build/omc_a64.om > seed/out/omc
    chmod 755 seed/out/omc

    build/omc_compose --target a64macos --out build/omc_macos.om
    seed/out/omc-x86_64 < build/omc_macos.om > seed/out/omc-macos
    chmod 755 seed/out/omc-macos
    ;;
  *)
    echo "NOT_RUN: build-hosts requires Linux aarch64 or Linux x86_64 (got $HOST)" >&2
    exit 3
    ;;
esac

sha256sum seed/out/omc seed/out/omc-x86_64 seed/out/omc-macos
ls -la seed/out/omc seed/out/omc-x86_64 seed/out/omc-macos
