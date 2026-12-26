#!/bin/sh
# SPDX-License-Identifier: MIT
set -eu
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
export OMC="$d/old-omc"
printf '%s\n' '#!/bin/sh' 'touch "$0.called"' 'exit 0' >"$OMC"
chmod +x "$OMC"
deny() {
    rc=0
    "$@" >"$d/out" 2>"$d/err" || rc=$?
    test "$rc" = 78
    test ! -s "$d/out"
    grep -q E_SEMANTICS_UNPROVEN "$d/err"
    test ! -e "$OMC.called"
}
deny sh seed/omega-from-seed.sh
deny sh seed/build-hosts.sh
deny sh apps/omega-diffusion/build-standalone.sh
deny bash seed/omc/gate-release-strict.sh --omc "$OMC" --allow-pre-m8 --receipt-json "$d/receipt"
test ! -e "$d/receipt"
bash seed/omc/gate-release-strict.sh --help >"$d/help"
test -s "$d/help"
if [ -n "${BIRTH:-}" ]; then
    deny "$BIRTH" --verify "$d/scratch"
    test ! -e "$d/scratch"
fi
