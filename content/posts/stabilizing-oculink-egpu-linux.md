---
title: "Fighting the Oculink Bus: Stabilizing Gen4 eGPUs on Linux"
date: 2026-06-29T14:00:00-04:00
draft: false
tags: ["Arch Linux", "Oculink", "eGPU", "Local AI", "Hardware"]
categories: ["System Administration", "Hardware Hacking"]
---

If you’ve tried to build a compact, bare-metal local AI inference node using a modern AMD mini-PC and an external NVIDIA dGPU via Oculink, you’ve probably stared at a screen full of AER (Advanced Error Reporting) logs right before your system dropped the link down to a crawl.

Standard consumer hardware handles PCIe power management and driver heuristics like a mobile laptop. The moment your LLM server drops to idle, the kernel downshifts your lane speeds. The moment a heavy prompt eval hits, transient power spikes or minor cable torque kills the connection entirely.

I spent weeks in the trenches getting an MSI RTX 3060 running flawlessly at stable Gen4 x4 speeds under the `linux-zen` kernel. Here is the blunt-force configuration layer required to lock the bus open and stop the link degradation.

## 1. Stripping Kernel Power Controls

Out of the box, aggressive Active State Power Management (ASPM) will kill your link stability. You need to pass explicit overrides to your kernel command line to force the hardware to stay fully awake.

Modify your boot configuration (`/etc/default/grub` or your systemd-boot entries) to append these specific parameters:

```text
pcie_aspm=off pcie_port_pm=off ibt=off nvidia_drm.modeset=1
