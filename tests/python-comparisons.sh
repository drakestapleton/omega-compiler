#!/bin/sh
# SPDX-License-Identifier: MIT
# Run on Linux x86-64 with an absolute OMC path or omc on PATH.
set -eu
omc=${OMC:-omc}
dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
run_branch() {
    printf 'def main() -> int:\n    x = 2\n    if %s:\n        return 11\n    return 22\n' "$1" >"$dir/src"
    "$omc" --mode python --target x86linux --out "$dir/prog" <"$dir/src"
    rc=0
    "$dir/prog" || rc=$?
    if [ "$rc" -ne "$2" ]; then
        echo "$1 returned $rc, expected $2" >&2
        exit 1
    fi
}
run_branch 'not x == 1' 11
run_branch 'not (x == 1)' 11
run_branch '(not x) == 1' 22
run_branch 'not x < 3' 22
run_branch 'not x == 1 and x == 0' 22
run_branch 'not x == 2 or x == 2' 11
run_branch 'not not x == 2' 11
run_branch 'x > 1 and x < 3' 11
run_branch '(5 > 4) > 3' 22
run_branch '5 > (4 > 3)' 11
for expr in '5 > 4 > 3' '1 < 2 < 2' '1 < 2 + 1 != 4' 'not 0 < 2 <= 3'; do
    for opt in --emit-om2 --emit-ir --sem-id '--target x86linux' '--target wasm'; do
        if printf 'def main() -> int:\n    return %s\n' "$expr" | "$omc" --mode python $opt >"$dir/out" 2>"$dir/err"; then
            echo "unexpected acceptance of $expr" >&2
            exit 1
        fi
        test ! -s "$dir/out"
        grep -q 'line 2: .*unsupported construct' "$dir/err"
    done
done
echo 'int main(void){return 5>4>3;}' | "$omc" --mode c --target x86linux --out "$dir/c"
"$dir/c"
