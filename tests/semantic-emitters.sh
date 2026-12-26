#!/bin/sh
# SPDX-License-Identifier: MIT
# EMITTERS contains individually built tools named by the manifest's uapp_u_ suffix.
set -eu
tools=$(cd "${EMITTERS:?supply standalone emitter directory}" && pwd)
dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
cd "$dir"
printf 'previous artifact\n' >prior
cp prior keep
deny() {
    name=$1
    shift
    rc=0
    "$tools/$name" "$@" </dev/null >stdout 2>stderr || rc=$?
    test "$rc" = 78
    grep -q E_SEMANTICS_UNPROVEN stderr
    test ! -s stdout
    cmp prior keep
    test ! -e new
}
deny pjrt_x86 keep
deny pjrt_x86 new
deny br_shlib lib table object keep
deny br_shlib call table new
deny br_native c
deny br_native freest
deny mp_main morph --out keep
deny mp_main selftest --out-dir new
for name in syn_cuda syn_rt syn_blas syn_blt; do deny "$name"; done
for f in lib*.so*; do test ! -e "$f"; done
