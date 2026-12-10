echo "Clear VGA forwarding on the MacBookPro11,3 NVIDIA upstream bridge after nouveau binds"

# Fresh installs get the same units from install/hardware/apple/fix-gmux-bridge.sh.
if [[ ! -x /usr/bin/omarchy-gmux-bridge ]]; then
  echo "Waiting for omarchy package to ship omarchy-gmux-bridge"
  exit 75
fi

source "$OMARCHY_PATH/install/hardware/apple/fix-gmux-bridge.sh"
