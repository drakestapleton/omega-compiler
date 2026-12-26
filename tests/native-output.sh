#!/bin/sh
# SPDX-License-Identifier: MIT
set -eu
omc=${OMC:-omc}
dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
printf 'int main(void){return 42;}\n' >"$dir/good.c"
printf 'prior artifact\n' >"$dir/prior"
check_failure() {
    target=$1
    src=$2
    cp "$dir/prior" "$dir/keep"
    for out in "$dir/keep" "$dir/fresh"; do
        if printf '%s\n' "$src" | "$omc" --mode c --target "$target" --out "$out" >"$dir/stdout" 2>"$dir/err"; then
            echo "unexpected success on $target" >&2
            exit 1
        fi
        test -s "$dir/err"
        test ! -s "$dir/stdout"
        cmp "$dir/prior" "$dir/keep"
        test ! -e "$dir/fresh"
    done
}
for target in x86linux a64linux rv64 wasm; do
    check_failure "$target" 'int main(void){return banana;}'
    check_failure "$target" 'int main(void){return ;'
    "$omc" --mode c --target "$target" <"$dir/good.c" >"$dir/ref"
    test -s "$dir/ref"
    "$omc" --mode c --target "$target" --out "$dir/keep" <"$dir/good.c" >"$dir/stdout"
    test ! -s "$dir/stdout"
    cmp "$dir/ref" "$dir/keep"
done
if "$omc" --mode c --target x86linux --out "$dir/missing/file" <"$dir/good.c" >"$dir/stdout" 2>"$dir/err"; then
    exit 1
fi
test ! -s "$dir/stdout"
test -s "$dir/err"
