#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APPLY="$ROOT/build/apply_features.sh"
BUILD="$ROOT/build/build.sh"
PROFILE="$ROOT/scripts/build_profile.sh"

fail() { echo "FAIL: $*" >&2; exit 1; }
require_grep() { local pat="$1" file="$2" msg="$3"; grep -Eq "$pat" "$file" || fail "$msg"; }
reject_grep() {
  local pat="$1" msg="$2"; shift 2
  if grep -Eq "$pat" "$@"; then
    fail "$msg"
  fi
}

source "$PROFILE"
CONST_CLANG="clang-$(sed -n 's/^CLANG_VERSION=\([^[:space:]]\+\)$/\1/p' "$ROOT/build.config.constants" | head -n1)"
[[ "$BUILD_CLANG" == "$CONST_CLANG" ]] || fail "Toolchain drift: profile=$BUILD_CLANG constants=$CONST_CLANG"
[[ "$BUILD_TOOLCHAIN_REPO" == "toolchain_samsung_${BUILD_SOC}" ]] || fail "Toolchain repo must match SoC: $BUILD_TOOLCHAIN_REPO"

require_grep 'KMI_GENERATION=' "$BUILD" "build.sh must read KMI_GENERATION from build.config.common"
require_grep 'KBUILD_BUILD_USER=' "$BUILD" "build.sh must set KBUILD_BUILD_USER"
require_grep 'KBUILD_BUILD_HOST=' "$BUILD" "build.sh must set KBUILD_BUILD_HOST"

reject_grep 'curl|git clone|WildKernels|IP6_NF_NAT_FIX_MARKER|unicode_bypass_fix|early_assert|yucca_token|gki_ptrace' \
  "Retired hacks must stay removed" "$APPLY" "$BUILD"
reject_grep 'ReSukiSU/|susfs4ksu|Super-Builders|fetch_kernelsu\.sh' \
  "Built-in root dependencies must stay removed" "$APPLY" "$BUILD"
reject_grep 'YUCCA_FAST_CHARGE|yucca_fast_charge|YuccaA|Yucca_A|NTSYNC|ntsync|droidspaces|SYSVIPC' \
  "Removed features and third-party branding must stay absent" "$APPLY" "$BUILD"

for f in \
  "$ROOT/build/features/baseband-guard/Kconfig" \
  "$ROOT/build/features/rekernel/Kconfig" \
  "$ROOT/build/features/prio_uid_filter.patch"; do
  [[ -f "$f" ]] || fail "Missing vendored feature asset: $f"
done

for removed in fast_charge ntsync droidspaces; do
  [[ ! -e "$ROOT/build/features/$removed" ]] || fail "Removed feature directory still exists: $removed"
done

require_grep '\-e NETFILTER_XT_SET' "$BUILD" "build.sh must enable NETFILTER_XT_SET"
require_grep '\-d REKERNEL_LEGACY_NETLINK' "$BUILD" "build.sh must disable legacy ReKernel transport"
reject_grep '\-e REKERNEL_LEGACY_NETLINK' "build.sh must not enable legacy ReKernel transport" "$BUILD"
legacy_default=$(sed -n '/^config REKERNEL_LEGACY_NETLINK/,/^endmenu/p' \
  "$ROOT/build/features/rekernel/Kconfig" | grep -E '^[[:space:]]*default ')
[[ "$legacy_default" =~ default[[:space:]]+n$ ]] || fail "ReKernel must default to Generic Netlink"
require_grep 'REKERNEL_MAJOR_VERSION[[:space:]]+"11\.6"' "$ROOT/build/features/rekernel/rekernel.h" \
  "ReKernel must remain on official 11.6"

python3 "$ROOT/scripts/check_lkm.py" source "$ROOT"
echo "feature integration checks passed (${BUILD_SOC})"
