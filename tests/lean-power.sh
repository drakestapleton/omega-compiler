#!/bin/sh
# SPDX-License-Identifier: MIT
set -eu
omc=${OMC:-omc}
dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
reject_power() {
  src=$1
  shift
  if printf '%s\n' "$src" | "$omc" --mode lean "$@" >"$dir/out" 2>"$dir/err"; then
    echo "unexpected success: $src ($*)" >&2
    exit 1
  fi
  test ! -s "$dir/out"
  grep -q 'line 1: .*Lean exponentiation' "$dir/err"
}
for option in --emit-om2 --emit-ir --sem-id; do
  reject_power 'def main : Int := 2 ^ 3' "$option"
done
for target in x86linux a64linux rv64 wasm; do
  reject_power 'def main : Int := 2^3' --target "$target"
done
reject_power 'def pow (x : UInt64) : UInt64 := x ^ 2' --emit-om2
reject_power 'theorem p : 2 ^ 3 = 8 := by rfl' --emit-evp
# Both genuine XOR spellings must remain supported.
echo 'def main : Int := 2 ^^^ 3' | "$omc" --mode lean --emit-om2 >"$dir/xor"
grep -q 'xor ' "$dir/xor"
echo 'int main(void){return 2 ^ 3;}' | "$omc" --mode c --emit-om2 >"$dir/xor"
grep -q 'xor ' "$dir/xor"
