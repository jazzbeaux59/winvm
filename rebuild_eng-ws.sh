#!/bin/bash
# Delete existing VM and disk, then recreate using createvm.sh

VM_NAME="eng-ws"
DISK_PATH="/var/lib/libvirt/images/${VM_NAME}.qcow2"

echo "Shutting down and undefining VM if exists..."
if virsh dominfo "$VM_NAME" >/dev/null 2>&1; then
  virsh shutdown "$VM_NAME" || true
  sleep 5
  virsh destroy "$VM_NAME" || true
  virsh undefine "$VM_NAME" --remove-all-storage
fi

echo "Deleting disk file if it exists..."
if [ -f "$DISK_PATH" ]; then
  rm -f "$DISK_PATH"
fi

echo "Recreating VM..."
./createvm.sh

