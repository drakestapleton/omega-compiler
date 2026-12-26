#!/bin/sh
# SPDX-License-Identifier: MIT
# Run on Linux x86-64. Expected values checked with Lean 4.19 #eval (... : Int).
set -eu
omc=${OMC:-omc}
dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
check() {
    echo "def main : Int := ($1) + 20" | "$omc" --mode lean --target x86linux --out "$dir/prog"
    rc=0
    "$dir/prog" || rc=$?
    if [ "$rc" != "$2" ]; then
        echo "$1 (plus 20) expected $2, got $rc" >&2
        exit 1
    fi
}
check '-7 / 2' 16
check '-7 % 3' 22
check '7 / -3' 18
check '7 % -3' 21
check '-7 / -3' 23
check '-7 % -3' 22
check '-6 / 3' 18
check '-6 % 3' 20
check '7 / 0' 20
check '7 % 0' 27
check '-7 % 0' 13
check '0 / 0' 20
for expr in 'x / 2' 'x % 3' '7 / x' 'x / 0'; do
    if echo "def f (x : Int) : Int := $expr" | "$omc" --mode lean --emit-om2 >"$dir/out" 2>"$dir/err"; then
        echo "unexpected success on $expr" >&2
        exit 1
    fi
    test ! -s "$dir/out"
    grep -q 'unsupported construct' "$dir/err"
done
# Do not apply Euclidean rounding to C or break unsigned Lean GCD.
echo 'int main(void){return (-7/2)+3;}' | "$omc" --mode c --target x86linux --out "$dir/c"
"$dir/c"
"$omc" --mode lean --sem-id <examples/uncol/gcd.lean >"$dir/lean"
"$omc" --mode c --sem-id <examples/uncol/gcd.c >"$dir/ref"
cmp "$dir/ref" "$dir/lean"
echo 'def f (x : UInt64) : UInt64 := x / 2' | "$omc" --mode lean --emit-om2 >"$dir/u"
grep -q 'div ' "$dir/u"
