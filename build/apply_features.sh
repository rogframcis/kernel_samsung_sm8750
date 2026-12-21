#!/usr/bin/env bash
set -euo pipefail
KROOT="$(pwd)"
MODE="${MODE:-lkm}"
HERE="$(cd "$(dirname "$0")" && pwd)"
FEATURES="$HERE/features"

[[ "$MODE" == lkm ]] || { echo "ERROR: Only lkm is maintained." >&2; exit 2; }
[[ ${APPLY_SUSFS:-0} == 0 && ${APPLY_ZEROMOUNT:-0} == 0 ]] || { echo "ERROR: Built-in root features have been retired." >&2; exit 2; }
python3 "$KROOT/scripts/check_lkm.py" source "$KROOT"

log(){ echo "[features:$MODE] $*"; }
die(){ log "ERROR: $*" >&2; exit 1; }

require_patch(){ # patchfile label
  [ -f "$1" ] || die "Missing required patch: $2 ($1)"
  if /usr/bin/patch -p1 -R --forward --dry-run --batch --fuzz=3 <"$1" >/dev/null 2>&1; then
    log "=already $2"
  elif /usr/bin/patch -p1 --forward --batch --fuzz=3 --no-backup-if-mismatch <"$1"; then
    log "+ok $2"
  else
    die "Required patch failed: $2; retain .rej files and use a clean build worktree"
  fi
}

############################################################
log "1/3 Baseband-guard"
[ -f "$FEATURES/baseband-guard/Kconfig" ] || die "Vendored Baseband-guard missing"
rm -rf security/baseband-guard
cp -a "$FEATURES/baseband-guard" security/baseband-guard
grep -q 'security/baseband-guard/Kconfig' security/Kconfig || \
  sed -i '/^endmenu/i source "security/baseband-guard/Kconfig"' security/Kconfig
grep -Fq 'obj-$(CONFIG_BBG) += baseband-guard/' security/Makefile || \
  printf '\nobj-$(CONFIG_BBG) += baseband-guard/\n' >> security/Makefile
log "  baseband-guard ok"

log "2/3 Re:Kernel 11.6"
[ -f "$FEATURES/rekernel/Kconfig" ] || die "Vendored Re:Kernel missing"
rm -rf drivers/rekernel
cp -a "$FEATURES/rekernel" drivers/rekernel
grep -q 'drivers/rekernel/Kconfig' drivers/Kconfig || \
  sed -i '/^endmenu/i source "drivers/rekernel/Kconfig"' drivers/Kconfig
grep -q 'rekernel/' drivers/Makefile || \
  printf '\nobj-$(CONFIG_REKERNEL) += rekernel/\n' >> drivers/Makefile
log "  rekernel ok"

log "3/3 Priority UID filter"
require_patch "$FEATURES/prio_uid_filter.patch" prio_uid_filter

log "feature application complete"
