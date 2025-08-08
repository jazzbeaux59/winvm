# Create Windows Server VMs in Ubuntu

Scripts and resources to create and configure a **Windows Server 2022** virtual machine on an **Ubuntu** host using **KVM/QEMU** with a bridged network.

## Table of Contents

1. [Introduction](#introduction)
2. [Contents](#contents)
3. [Requirements](#requirements)
   - [Obtaining Required ISO Files](#obtaining-required-iso-files)
4. [Step-by-Step Setup](#step-by-step-setup)
5. [Stopping and Restarting VMs](#stopping-and-restarting-vms)
6. [Notes](#notes)

## Introduction

This project provides shell and PowerShell scripts to:

- Create a Windows Server 2022 VM on Ubuntu using KVM/QEMU.
- Configure a bridged network connection.
- Install VirtIO drivers and enable essential post-install configurations (RDP, static IP, updates).

## Contents

| File | Description |
|---|---|
| **createvm.sh** | Creates a new Windows Server 2022 VM with a VirtIO disk and bridged network connection. |
| **rebuild_eng-ws_vm.sh** | Deletes an existing Windows Server VM and its disk, then recreates it from scratch. |
| **mount_virtio_and_start.sh** | Attaches the VirtIO ISO to the VM’s CD-ROM drive and starts the VM for driver installation. |
| **PostInstall-WinServer2022.ps1** | PowerShell script to run inside Windows after installation. Enables RDP, sets a static IP, installs VirtIO drivers, and runs Windows Update. |

## Requirements

- Ubuntu host with **KVM/QEMU** and **libvirt** installed.
- Working bridged network interface (e.g., `br0`) on the host.
- Sufficient RAM and CPU for the VM.
- **Windows Server 2022 ISO** and **VirtIO ISO**.
- Administrator (sudo) privileges on the host.

### Obtaining Required ISO Files

#### 1. Windows Server 2022 Evaluation ISO

Download from Microsoft: <https://www.microsoft.com/en-us/evalcenter/evaluate-windows-server-2022>

Save as:

```bash
iso/SERVER_EVAL_x64FRE_en-us.iso
```

#### 2. VirtIO Drivers ISO

Download the latest stable release: <https://fedorapeople.org/groups/virt/virtio-win/direct-downloads/stable-virtio/>

Save as:

```bash
iso/virtio-win-0.1.271.iso
```

#### 3. Copy to libvirt Images Directory

Before creating or starting the VM:

```bash
sudo cp ./iso/SERVER_EVAL_x64FRE_en-us.iso /var/lib/libvirt/images/
sudo cp ./iso/virtio-win-0.1.271.iso /var/lib/libvirt/images/
```

## Step-by-Step Setup

1. **Install KVM, libvirt, and virt-manager**

   ```bash
   sudo apt update
   sudo apt install qemu-kvm libvirt-daemon-system libvirt-clients bridge-utils virt-manager
   sudo systemctl enable --now libvirtd
   ```

2. **Verify bridge network**

   ```bash
   ip link show br0
   ```

   If `br0` does not exist, configure it first.

3. **Place ISOs**

   Ensure both ISOs are in `/var/lib/libvirt/images/`.

4. **Create the VM**

   - Create without deleting existing VM:

     ```bash
     sudo ./createvm.sh
     ```

   - Delete existing VM and rebuild:

     ```bash
     sudo ./rebuild_eng-ws_vm.sh
     ```

5. **Start VM with VirtIO ISO attached**

   ```bash
   sudo ./mount_virtio_and_start.sh
   ```

6. **Windows Installation**

   - Boot from Windows ISO.
   - When no disks appear, click **Load driver** and browse to:

     ```bash
     viostor/2k22/amd64
     ```

   - Install the driver and continue installation.

7. **Post-install configuration**

   - Copy `PostInstall-WinServer2022.ps1` into the VM.
   - Edit variables for network configuration.
   - Run in elevated PowerShell:

     ```powershell
     Set-ExecutionPolicy Bypass -Scope Process -Force
     C:\Path\To\PostInstall-WinServer2022.ps1
     ```

   This will:

   - Enable Remote Desktop.
   - Configure a static IP.
   - Install VirtIO drivers.
   - Run Windows Update.

8. **Verify network**

   ```powershell
   ping 8.8.8.8
   ping google.com
   ```

   Connect via RDP to the static IP.

9. **Back up clean VM image**

   ```bash
   sudo cp /var/lib/libvirt/images/eng-ws.qcow2 /var/lib/libvirt/images/eng-ws-clean.qcow2
   ```

## Stopping and Restarting VMs

1. Gracefully shut down

   ```bash
   virsh shutdown eng-ws
   ```

2. Check state

   ```bash
   virsh domstate eng-ws
   ```

3. Force stop (if needed)

   ```bash
   virsh destroy eng-ws
   ```

4. Start VM

   ```bash
   virsh start eng-ws
   ```

## Notes

- Use a static IP outside your DHCP pool.
- You can reattach the VirtIO ISO anytime with:

  ```bash
  sudo ./mount_virtio_and_start.sh
  ```

- To change VM specs, edit `createvm.sh` or `rebuild_eng-ws_vm.sh`.
- Keep the VirtIO ISO for future driver updates.
