#!/bin/bash
# Create Windows Server VM with NAT network (default)

VM_NAME="eng-ws"
RAM_MB=8192
VCPUS=4
DISK_PATH="/var/lib/libvirt/images/${VM_NAME}.qcow2"
WIN_ISO="/var/lib/libvirt/images/SERVER_EVAL_x64FRE_en-us.iso"
VIRTIO_ISO="/var/lib/libvirt/images/virtio-win-0.1.271.iso"

virt-install \
  --name "$VM_NAME" \
  --ram "$RAM_MB" \
  --vcpus "$VCPUS" \
  --os-variant win2k22 \
  --disk path="$DISK_PATH",format=qcow2,bus=virtio,size=100 \
  --cdrom "$WIN_ISO" \
  --disk path="$VIRTIO_ISO",device=cdrom,readonly=on \
  --network network=default,model=virtio \
  --graphics spice \
  --video qxl \
  --noautoconsole

