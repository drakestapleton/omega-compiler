#!/bin/sh
# SPDX-License-Identifier: MIT
# Exercise a separately built Rung-5 compiler, not just the composed CLI.
set -eu
core=${OMC_CORE:?provide a standalone omc core binary}
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
for src in examples/uncol/gcd.om seed/omc/omc.om; do
    rc=0
    "$core" <"$src" >"$d/out" 2>"$d/err" || rc=$?
    test "$rc" = 78
    grep -q E_SEMANTICS_UNPROVEN "$d/err"
    test ! -s "$d/out"
done
