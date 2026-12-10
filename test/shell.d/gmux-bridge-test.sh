#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

test_tmp=$(mktemp -d)
trap 'rm -rf "$test_tmp"' EXIT

mock_bin=$test_tmp/bin
mkdir -p "$mock_bin"
bridge=$ROOT/bin/omarchy-gmux-bridge
log=$test_tmp/setpci.log

cat >"$mock_bin/setpci" <<'SH'
#!/bin/bash
printf '%s\n' "$*" >>"${OMARCHY_SETPCI_LOG:?}"
if [[ $* == *BRIDGE_CONTROL* && $* != *=* ]]; then
  printf '%s\n' "${OMARCHY_SETPCI_READ:-0000}"
fi
SH
chmod +x "$mock_bin/setpci"

cat >"$mock_bin/omarchy-hw-match" <<'SH'
#!/bin/bash
[[ ${1:-} == "MacBookPro11,3" ]]
SH
chmod +x "$mock_bin/omarchy-hw-match"

run_bridge() {
  : >"$log"
  PATH="$mock_bin:$PATH" \
    OMARCHY_SETPCI=$mock_bin/setpci \
    OMARCHY_SETPCI_LOG=$log \
    OMARCHY_SETPCI_READ=$1 \
    "$bridge"
}

wrote_mask() {
  grep -F 'BRIDGE_CONTROL=0000:0008' "$log" >/dev/null
}

wrote_anything() {
  grep -E 'BRIDGE_CONTROL=' "$log" >/dev/null
}

run_bridge 0008
wrote_mask || fail "VGA Enable (0x8) is cleared with setpci mask 0000:0008" "$(<"$log")"
pass "VGA Enable is cleared with setpci's masked write"

run_bridge 000a
wrote_mask || fail "SERR (0x2) stays in the register; only bit 0x8 is masked" "$(<"$log")"
if grep -E 'BRIDGE_CONTROL=000[02]($| )' "$log" >/dev/null; then
  fail "must not write a full BRIDGE_CONTROL value" "$(<"$log")"
fi
pass "other BRIDGE_CONTROL bits are left to setpci's mask"

run_bridge 0000
wrote_anything && fail "already-clear VGA Enable must not write" "$(<"$log")"
pass "already-clear VGA Enable is a no-op write"

run_bridge 0002
wrote_anything && fail "SERR-only BRIDGE_CONTROL must not write" "$(<"$log")"
pass "SERR-only BRIDGE_CONTROL is a no-op write"

cat >"$mock_bin/omarchy-hw-match" <<'SH'
#!/bin/bash
exit 1
SH
chmod +x "$mock_bin/omarchy-hw-match"
: >"$log"
PATH="$mock_bin:$PATH" OMARCHY_SETPCI=$mock_bin/setpci OMARCHY_SETPCI_LOG=$log OMARCHY_SETPCI_READ=0008 "$bridge"
if grep -E . "$log" >/dev/null; then
  fail "non-MacBookPro11,3 must not call setpci" "$(<"$log")"
fi
pass "non-MacBookPro11,3 is a no-op"
