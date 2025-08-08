#!/bin/bash
# Ensure VirtIO ISO is mounted in the VM's CD-ROM, then start the VM.
# Usage: sudo ./mount_virtio_and_start.sh [VM_NAME] [/path/to/virtio.iso]

set -euo pipefail

VM_NAME="${1:-winserver}"
VIRTIO_ISO="${2:-/var/lib/libvirt/images/virtio-win-0.1.271.iso}"

require() {
  command -v "$1" >/dev/null 2>&1 || { echo "Missing command: $1"; exit 1; }
}

require virsh
require awk
require sed
require grep

if [[ $EUID -ne 0 ]]; then
  echo "Please run as root (sudo)."
  exit 1
fi

if [[ ! -f "$VIRTIO_ISO" ]]; then
  echo "VirtIO ISO not found: $VIRTIO_ISO"
  exit 1
fi

systemctl is-active --quiet libvirtd || systemctl start libvirtd || true

# Make sure the domain exists
if ! virsh dominfo "$VM_NAME" >/dev/null 2>&1; then
  echo "VM '$VM_NAME' not found. Use the create/rebuild script first."
  exit 1
fi

# Find any existing cdrom target (e.g., hda, sda, sdb, etc.)
CDROM_TARGET="$(virsh dumpxml "$VM_NAME" \
  | awk -F"[<>]" '/<disk/{flag=0} /<disk.*device=.cdrom./{flag=1} flag && /<target dev=/{print $3; exit}')"

# If there isn't a cdrom defined, add one (offline to persist) on SATA as sdb
if [[ -z "${CDROM_TARGET:-}" ]]; then
  echo "No CD-ROM found; attaching a new one as sdb..."
  virsh attach-disk "$VM_NAME" "$VIRTIO_ISO" sdb \
    --type cdrom --mode readonly --config
  CDROM_TARGET="sdb"
else
  # Insert/replace media in the existing cdrom
  echo "CD-ROM found at target '$CDROM_TARGET'; inserting VirtIO ISO..."
  # Try live change; if domain is shut off, do --config and start later
  if virsh domstate "$VM_NAME" | grep -qi running; then
    virsh change-media "$VM_NAME" "$CDROM_TARGET" --insert "$VIRTIO_ISO" --force
  else
    # Ensure ISO is set for next boot
    virsh change-media "$VM_NAME" "$CDROM_TARGET" --insert "$VIRTIO_ISO" --config --force || true
  fi
fi

# Start the VM if it isn't running
if ! virsh domstate "$VM_NAME" | grep -qi running; then
  echo "Starting VM '$VM_NAME'..."
  virsh start "$VM_NAME"
fi

echo "VirtIO ISO mounted on '$VM_NAME' CD-ROM ($CDROM_TARGET): $VIRTIO_ISO"
echo "Inside Windows, it should appear as drive E: (or another letter)."

# Optional: open console if virt-viewer is installed
if command -v virt-viewer >/dev/null 2>&1; then
  echo "Launching virt-viewer… (Ctrl+Q to quit)"
  virt-viewer --connect qemu:///system "$VM_NAME" || true
else
  echo "Tip: install virt-viewer for a GUI console: sudo apt install virt-viewer"
fi

