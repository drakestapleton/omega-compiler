#!/bin/sh
# SPDX-License-Identifier: MIT
set -eu
omc=${OMC:-omc}
dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
reject() {
    src=$1
    shift
    printf '%s\n' "$src" >"$dir/input"
    if "$omc" --mode lean "$@" <"$dir/input" >"$dir/out" 2>"$dir/err"; then
        echo "unexpected theorem success: $src" >&2
        exit 1
    fi
    test ! -s "$dir/out"
    if [ "$#" -eq 0 ]; then
        grep -q E_SEMANTICS_UNPROVEN "$dir/err"
    else
        grep -q rfl "$dir/err"
    fi
}
bad='theorem wrong : 2 + 3 = 6 := by rfl'
reject "$bad" --emit-evp
reject "$bad"
reject "$bad" --emit-evp --out "$dir/absent"
test ! -e "$dir/absent"
reject 'theorem wrong : 0 = 1 := by rfl' --emit-evp
reject 'theorem wrong (x : Nat) : x = x + 1 := by rfl' --emit-evp
reject 'theorem wrong (x y : Nat) : x = y := by rfl' --emit-evp
reject 'theorem wrong : missing = missing := by rfl' --emit-evp
reject 'theorem wrong : 255 + 1 = 0 := by rfl' --emit-evp
reject 'theorem wrong (x : Nat) : x + 1 = x + 2 := by rfl' --emit-evp
reject 'theorem wrong : 2 - 1 = 1 := by rfl' --emit-evp
printf 'prior artifact\n' >"$dir/keep"
cp "$dir/keep" "$dir/prior"
reject "theorem good : 2 + 3 = 5 := by rfl
$bad" --emit-evp --out "$dir/keep"
grep -q 'line 2:' "$dir/err"
cmp "$dir/keep" "$dir/prior"
"$omc" --mode lean --emit-evp <examples/uncol/ident.lean >"$dir/valid"
grep -q '^theorem User.mul_add_check' "$dir/valid"
grep -q '^theorem User.add_zero_r' "$dir/valid"
cat >"$dir/open.lean" <<'LEAN'
theorem identity (x : Nat) : x = x := by rfl
theorem right_zero (x : Nat) : x * 0 = 0 := by rfl
theorem nested : (2 + 3) * 4 = 20 := by rfl
LEAN
"$omc" --mode lean --emit-evp <"$dir/open.lean" >"$dir/open"
grep -q '^theorem User.nested' "$dir/open"
if [ -n "${EVIDENTIA_KERNEL:-}" ] || [ -n "${EVIDENTIA_STORE:-}" ]; then
    for casefile in valid open; do
        "${EVIDENTIA_STORE:?}" author "$dir/$casefile" "$dir/$casefile.omev2"
        "${EVIDENTIA_KERNEL:?}" --verify-v2 "$dir/$casefile.omev2" --no-axioms
    done
fi
