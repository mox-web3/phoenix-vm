<div align="center">

# Phoenix OS v1.0

**One-click isolated Kali Linux + Whonix Tor Gateway workstation for Windows 10/11.**  
Powered by native QEMU + WHPX acceleration — no VirtualBox or VMware required.

<a href="https://github.com/mox-web3/phoenix-vm"><img src="https://img.shields.io/badge/Platform-Windows%2010%2F11-0078D6?style=for-the-badge&logo=windows" alt="Platform"></a>
<a href="https://qemu.weilnetz.de/w64/"><img src="https://img.shields.io/badge/Engine-QEMU%20%2B%20WHPX-FF6B00?style=for-the-badge" alt="Hypervisor"></a>
<a href="https://huggingface.co/datasets/karixweb/phoenix-vm/resolve/main/PhoenixOS_v1.zip"><img src="https://img.shields.io/badge/Bundle-2.91%20GB-2EA043?style=for-the-badge" alt="Size"></a>
<a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-blue?style=for-the-badge" alt="License"></a>

[**Download PhoenixOS_v1.zip (2.91 GB)**](https://huggingface.co/datasets/karixweb/phoenix-vm/resolve/main/PhoenixOS_v1.zip) • [**Quick Start**](#quick-start) • [**Security Architecture**](#security-architecture) • [**FAQ**](#faq--troubleshooting)

</div>

---

## Why Phoenix OS?

Setting up a properly isolated Kali + Whonix lab on Windows usually means fighting VirtualBox networking bugs, leaky clipboards, and heavy RAM overhead. **Phoenix OS** packages both VMs into a portable, standalone **2.91 GB** QEMU bundle with an automated launcher, dynamic RAM scaling, and a live security watchdog.
<img width="631" height="373" alt="Screenshot 2026-12-14 010242" src="https://github.com/user-attachments/assets/119ee71f-23c4-47a3-87fe-0f10947fe675" />
<img width="1275" height="486" alt="Screenshot 2026-12-14 010701" src="https://github.com/user-attachments/assets/6c8cded5-2a7b-441b-9699-66c83db453cf" />
<img width="507" height="208" alt="Screenshot 2026-12-14 010405" src="https://github.com/user-attachments/assets/95f36325-4484-466f-9fc4-086e56af7e16" />

---

## Download & Verification

| Item | Details |
| :--- | :--- |
| **Release Bundle** | [PhoenixOS_v1.zip (2.91 GB — Hugging Face)](https://huggingface.co/datasets/karixweb/phoenix-vm/resolve/main/PhoenixOS_v1.zip) |
| **SHA256 Checksum** | `8CE654913DEA404356717A478088667E0DA21954F65782B2013AF8AD36632B30` |

Verify the download in Windows CMD before extracting:
```cmd
certutil -hashfile PhoenixOS_v1.zip SHA256
```

---

## Security Architecture

- **Forced Tor-Only Routing:** Kali runs with `restrict=on` on its host interface and IPv6 disabled. All outbound traffic is routed exclusively through the Whonix Gateway over a private local UDP socket (`127.0.0.1:5597 <-> 5598`).
- **Live Security Watchdog:** Continuously monitors Gateway health, Tor status (`check.torproject.org/api/ip`), and active RDP/SSH session counts. Triggers an immediate Windows alert popup if Tor drops, a VM stops, or unexpected/multiple SSH or RDP connections appear.
- **Hardened RDP Profile:** Automatically launches RDP with clipboard, local drives, printers, USB redirection, microphone capture, and camera access disabled.
- **Auto-RAM & Cross-CPU Support:** Automatically allocates `4 GB RAM / 4 cores` (Whonix `1 GB`) on 12 GB+ PCs and scales down to `2 GB RAM / 2 cores` (Whonix `768 MB`) on 8 GB laptops. Automatically matches AMD (`EPYC`) and Intel (`Skylake-Client`) CPU & SMBIOS profiles with `-hypervisor` enabled.
- **Zero-Clutter Launcher:** Portable `%~dp0` paths, automatic `gw_key` permission hardening (`icacls`), and clean error reporting without leaving log junk inside your folder.

---

## System Requirements

| Requirement | Minimum | Recommended |
| :--- | :--- | :--- |
| **OS** | Windows 10 / 11 (64-bit) | Windows 11 (64-bit) |
| **RAM** | 8 GB (Auto-RAM mode) | 16 GB+ (Full mode) |
| **CPU** | x86_64 with `VT-x` / `AMD-V` enabled in BIOS | 4+ cores |
| **Storage** | 10 GB free (local drive, outside OneDrive) | SSD with 15 GB+ free |

---

## Quick Start

### 1. Extract the Bundle
Extract `PhoenixOS_v1.zip` to a local folder **outside OneDrive** (for example, `C:\PhoenixOS_v1`).

### 2. First-Time Setup (Run Once)
Right-click **`phoenix-setup.bat`** and select **Run as administrator**.  
It automatically checks your RAM, Windows OpenSSH, installs **QEMU** via `winget` (if missing), and enables **Windows Hypervisor Platform (WHPX)** (if disabled).
> If WHPX was just enabled, restart your PC once before launching.

### 3. Launch Phoenix OS
Double-click **`Phoenix_Start.bat`**.  
Wait for `[OK] Tor connected.` and `[OK] Kali Workstation ready.` — RDP will open automatically.

### Default Credentials

| Machine | Username | Default Password |
| :--- | :--- | :--- |
| **Kali Workstation** | `kali` | `kali` |
| **Whonix Gateway** | `user` | `changeme` |

> **Security Notice:** Change both default passwords immediately after your first login using `passwd`.

---

## Local Ports & SSH Access

All forwarded ports are bound strictly to `127.0.0.1` (not exposed to your LAN or internet):

| Service | Port | Direct Command |
| :--- | :--- | :--- |
| **Kali RDP (Auto)** | `3395` | `mstsc /v:127.0.0.1:3395` |
| **Kali SSH** | `2242` | `ssh -p 2242 -o StrictHostKeyChecking=no -o UserKnownHostsFile=NUL kali@127.0.0.1` |
| **Whonix Gateway SSH** | `2244` | `ssh -p 2244 -i gw_key -o StrictHostKeyChecking=no -o UserKnownHostsFile=NUL user@127.0.0.1` |

---

## Clean Shutdown

Always shut down both VMs cleanly to prevent `.qcow2` filesystem corruption:
1. Inside Kali, run `sudo poweroff` (or shut down from the desktop menu).
2. Inside Whonix Gateway, run `sudo poweroff` via SSH.
3. Close the Watchdog console window once both VMs have stopped.

---

## FAQ & Troubleshooting

<details>
<summary><b>QEMU fails to boot or WHPX error appears</b></summary>

1. Run `phoenix-setup.bat` as Administrator to ensure **Windows Hypervisor Platform** is enabled.
2. Reboot into BIOS/UEFI and verify CPU Virtualization (`AMD-V` / `SVM` or `Intel VT-x`) is enabled.
3. Make sure the `PhoenixOS_v1` folder is **not** inside a OneDrive-synced folder (OneDrive locks `.qcow2` disk files).
</details>

<details>
<summary><b>Watchdog shows a Security Alert popup when I open SSH</b></summary>

This is expected behavior. The Watchdog alerts you whenever an active SSH session connects to the Whonix Gateway (`2244`), or when more than one SSH (`2242`) or RDP (`3395`) session connects to Kali simultaneously.
</details>

---

## Disclaimer & Licenses

This project is released strictly for **educational purposes, privacy research, and authorized cybersecurity lab environments**.  
The launcher and setup scripts in this repository are licensed under the [MIT License](LICENSE). Kali Linux and Whonix remain under their respective upstream open-source licenses.
