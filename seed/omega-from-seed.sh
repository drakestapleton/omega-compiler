#!/bin/sh
# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Drake Stapleton <drake@aienos.com>
# omega-from-seed.sh -- compatibility entry point for the pure seeded-Omega birth coordinator.
# All birth logic (Rung-0..5: seed0 -> hex1 -> asm2 -> om4 -> omc_boot 3-stage fixpoint ->
# diaggen -> 8-case size-record -> 4 names-pass probes; Rung-6: omc_compose -> omc-uni.units ->
# uni_stage1 -> uni_stage2 == uni_stage3 bit-exact fixpoint -> seed/out/omc) lives in pure seeded
# Omega: seed/build/birth.om. Zero Python on the delivery path. Always cold-bootstraps stage1
# from seed0.hex so no committed unverified seed/out/omc binary is ever trusted on the bootstrap path.
set -eu

# No trusted source-to-artifact validator exists yet. Stop before using any
# installed compiler, opening outputs or invoking an earlier bootstrap rung.
echo 'E_SEMANTICS_UNPROVEN: build and release require checked translation proofs' >&2
exit 78
HOST="$(uname -s)-$(uname -m)"
R=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
cd "$R"

B="build/seed/cold.$$"
mkdir -p "$B"
trap 'rm -rf "$B"' EXIT INT TERM

case "$HOST" in
  Linux-aarch64)
    # Cold-start bootstrap from seed0.hex: grow stage1, compile seed/build/birth.om, and run it.
    sh seed/rung0/load0.sh seed/rung0/seed0.hex "$B/seed0.bin"
    chmod 755 "$B/seed0.bin"
    "$B/seed0.bin" < seed/rung1/hex1.hex > "$B/hex1.bin"
    chmod 755 "$B/hex1.bin"
    "$B/hex1.bin" < seed/rung2/asm2.hex1 > "$B/asm2.bin"
    chmod 755 "$B/asm2.bin"
    cat seed/rung2/table.s2 seed/rung3/table3.s2 seed/rung4/table4.s2 seed/rung4/om4.s | "$B/asm2.bin" > "$B/om4.bin"
    chmod 755 "$B/om4.bin"
    "$B/om4.bin" < seed/omc/omc.om > "$B/stage1"
    chmod 755 "$B/stage1"
    cat seed/build/common.om seed/build/birth.om | "$B/stage1" > "$B/om-birth"
    chmod 755 "$B/om-birth"

    rc=0
    "$B/om-birth" "$@" || rc=$?
    exit "$rc"
    ;;
  Linux-x86_64)
    # Cold-start bootstrap from the 328-byte x86-64 seed0_x86_64.hex through Rung-5 and Rung-6 fixpoints.
    S0HEX=seed/substrate/m2_multi_isa/seed0_x86_64.hex
    X=seed/x86_64
    sh seed/rung0/load0.sh "$S0HEX" "$B/seed0"
    chmod 755 "$B/seed0"
    "$B/seed0" < "$S0HEX" > "$B/seed0.self"
    cmp -s "$B/seed0" "$B/seed0.self" || { echo "FAIL: seed0_x86_64 did not rebuild itself" >&2; exit 1; }

    "$B/seed0" < "$X/hex1_x86_64.hex" > "$B/hex1"
    chmod 755 "$B/hex1"
    "$B/hex1" < "$X/hex1_x86_64.hex1" > "$B/hex1.self"
    cmp -s "$B/hex1" "$B/hex1.self" || { echo "FAIL: hex1_x86_64 did not rebuild itself" >&2; exit 1; }

    "$B/hex1" < "$X/asm2_x86_64.hex1" > "$B/asm2"
    chmod 755 "$B/asm2"
    cat "$X/table_x86_64.s2" "$X/om4_x86_64.s" | "$B/asm2" > "$B/om4"
    chmod 755 "$B/om4"

    "$B/om4" < seed/omc/omc.om > "$B/stage1"
    chmod 755 "$B/stage1"

    { printf 'target x86linux\n'; cat seed/omc/omc.om; } > "$B/omc_x86.in"
    "$B/stage1" < "$B/omc_x86.in" > "$B/stage2"
    chmod 755 "$B/stage2"
    "$B/stage2" < "$B/omc_x86.in" > "$B/stage3"
    chmod 755 "$B/stage3"
    cmp -s "$B/stage2" "$B/stage3" || { echo "FAIL: x86-64 Rung-5 stage2 != stage3" >&2; exit 1; }

    { printf 'target x86linux\n'; cat seed/omc/uni/omc_compose.om; } | "$B/stage3" > "$B/omc_compose"
    chmod 755 "$B/omc_compose"
    "$B/omc_compose" --manifest seed/omc/uni/omc-uni.units --target x86linux > "$B/omc_uni.om"
    "$B/stage3" < "$B/omc_uni.om" > "$B/uni_stage1"
    chmod 755 "$B/uni_stage1"
    "$B/uni_stage1" < "$B/omc_uni.om" > "$B/uni_stage2"
    chmod 755 "$B/uni_stage2"
    cmp -s "$B/uni_stage1" "$B/uni_stage2" || { echo "FAIL: x86-64 Rung-6 uni_stage1 != uni_stage2" >&2; exit 1; }

    mkdir -p seed/out
    cp "$B/uni_stage2" seed/out/omc-x86_64
    chmod 755 seed/out/omc-x86_64
    sha256sum seed/out/omc-x86_64
    ;;
  *)
    echo "NOT_RUN: omega-from-seed requires Linux aarch64 or Linux x86_64 (got $HOST)" >&2
    exit 3
    ;;
esac
