#!/bin/sh
# SPDX-License-Identifier: MIT
set -eu
omc=${OMC:-omc}
dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
printf 'prior output\n' >"$dir/prior"
cp "$dir/prior" "$dir/keep"
printf 'int main(void) { return 42; }\n' >"$dir/src"
count=0
deny() {
    rc=0
    "$omc" "$@" <"$dir/src" >"$dir/stdout" 2>"$dir/stderr" || rc=$?
    if [ "$rc" != 78 ] || ! grep -q E_SEMANTICS_UNPROVEN "$dir/stderr"; then
        echo "missing proof refusal ($rc): $*" >&2
        cat "$dir/stderr" >&2
        exit 1
    fi
    test ! -s "$dir/stdout"
    test ! -e "$dir/new"
    cmp "$dir/prior" "$dir/keep"
    count=$((count + 1))
}
deny
for mode in auto om1 om2 omi om-mod oir oxir tile om3 om4 lang-strand mlir c python rust go zig js cuda lean custom; do
    set -- --mode "$mode"
    if [ "$mode" = custom ]; then set -- "$@" --lang-spec examples/uncol/lua.lang.tsv; fi
    deny "$@" --out "$dir/keep"
    for target in a64linux a64macos a64efi x86linux x86efi wasm stablehlo nki rv64 sm121 sm90 intel-xe spirv wgsl gfx942 tile-a64 sm103; do
        deny "$@" --target "$target" --out "$dir/keep"
    done
done
deny --target x86linux --out "$dir/new"
deny --build-app diffusion-parity --out "$dir/new"
deny --mode cuda --target sm121 --cubin
deny --target sm103 --op add
deny --mode c --emit-om2
deny --mode c --emit-ir
deny --mode c --sem-id
deny --native
deny --pack-native
deny --pair
deny --memory
deny --rv64
deny --model
deny --target sm121 --op add --cubin
deny --mode c --opt
deny --mode c --egraph
cp examples/uncol/gcd.om "$dir/src"
deny
deny --target x86linux
case "$omc" in /*) path=$omc;; *) path=$(command -v "$omc"); case "$path" in /*) ;; *) path=$PWD/$path;; esac;; esac
ln -s "$path" "$dir/omgc"
(omc="$dir/omgc"; deny)
"$omc" --print-langs >"$dir/langs"
"$omc" --print-chips >"$dir/chips"
"$omc" --help >"$dir/help"
"$omc" --build-app list >"$dir/apps"
for out in apps langs chips help; do test -s "$dir/$out"; done
"$omc" --mode lean --emit-evp <examples/uncol/ident.lean >"$dir/proof"
grep -q '^theorem User.mul_add_check' "$dir/proof"
echo "$count proof refusals plus compatibility alias and non-code controls passed"
