# Dual-GPU MacBookPro11,3: nouveau DRM init sets PCI_BRIDGE_CTL_VGA on the
# NVIDIA upstream bridge, and apple-gmux then drops PWM writes. Clear only
# that bit after the nouveau DRM node exists. Other dual-GPU gmux Macs need
# confirmation. Strict DMI gate: no-op everywhere else.

if omarchy-hw-match "MacBookPro11,3"; then
  echo "Detected MacBookPro11,3, applying gmux PCI bridge workaround..."

  sudo install -Dm644 "$OMARCHY_PATH/default/systemd/system/omarchy-gmux-bridge.service" \
    /etc/systemd/system/omarchy-gmux-bridge.service
  sudo install -Dm644 "$OMARCHY_PATH/default/udev/omarchy-gmux-bridge.rules" \
    /etc/udev/rules.d/99-omarchy-gmux-bridge.rules

  sudo systemctl daemon-reload
  sudo udevadm control --reload
  sudo systemctl start omarchy-gmux-bridge.service 2>/dev/null || true
fi
