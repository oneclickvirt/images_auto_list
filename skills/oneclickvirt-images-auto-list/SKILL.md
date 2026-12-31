---
name: oneclickvirt-images-auto-list
description: "Generate and verify OneClickVirt's public image seed catalogue."
metadata:
  repository: oneclickvirt/images_auto_list
  integration-version: "1.0.0"
---

# images_auto_list

## Scope

Generate and verify OneClickVirt's public image seed catalogue.

- Inspect auto.sh and its release filtering before changing images.txt. Preserve OS tag and architecture distinctions and retain the existing validation/filter tests.
- When a Release is being replaced, retain the previous snapshot for that repository. Never distribute .ci-stage- or .ci-backup- links. If an architecture disappears, verify the public download and the producer workflow before regenerating images.txt.
- The generated catalogue combines Linux image release assets with Android-x86 and BlissOS installer feeds, ReDroid and docker-android runtime tags, iDroid GHCR tags, and macOS installer/runtime references. Dynamic-source failures keep the pinned fallback set; a listed URL does not certify that a host can run it.
- iDroid entries need a compatible native ARM64 Linux host, kernel 5.13 or newer, `seccomp=unconfined`, at least 8 GB RAM and 40 GB disk, plus upstream firmware initialization. Verify these requirements before attempting deployment.
- ReDroid requires binderfs. Use _64only on ARM64 hosts without AArch32 EL0. Both 16.0.0 tags require /dev/ashmem or memfd with ASHMEM_GET_SIZE support. Android Emulator needs KVM, 8 vCPUs, 12 GiB of RAM and 16 GiB of disk. For iDroid tags flagged idroid_display_unavailable, select v0.8 or newer.

## Install and update

```bash
curl -fL --retry 3 https://raw.githubusercontent.com/oneclickvirt/images_auto_list/main/scripts/install_agent.py -o install_agent.py
python3 install_agent.py --client codex
```

The installer is also mirrored at `https://cnb.cool/oneclickvirt/images_auto_list/-/git/raw/main/scripts/install_agent.py`; add `--source cnb` to install from an immutable CNB snapshot (requires Git).

Use `--client claude` or `--client openclaw` for another client. Download and run again to update; `--ref` pins a source tag/commit. The installer verifies all SHA-256 checksums before replacing its files, preserves extra local files/client settings, and records the source commit in `install.json`.

This repository distributes a Skill without an MCP server; use its existing scripts or development APIs.

## Source and documentation

- [`auto.sh`](https://github.com/oneclickvirt/images_auto_list/blob/main/auto.sh)

- [集成安装说明 / Integration guide](https://www.spiritlhl.net/guide/agent_integrations.html)

Check the relevant source and current documentation before giving commands. Preserve requested version pins, data paths and native host identifiers. Distinguish actual program execution, isolated tests and unverified environments.
