# Minis Group

[简体中文](./README.md) | [繁體中文](./README.zh-TW.md) | **English**

[![License: GPLv3](https://img.shields.io/badge/License-GPLv3-blue.svg)](./LICENSE)
[![Platform: iOS](https://img.shields.io/badge/Platform-iOS-lightgrey.svg)](https://github.com/MoeinL/Minis-Group/releases/latest)
[![Release: IPA](https://img.shields.io/badge/Release-IPA-success.svg)](https://github.com/MoeinL/Minis-Group/releases/latest)

**Minis Group** is an iOS fork of [OpenMinis](https://github.com/OpenMinis/OpenMinis), distributed as an **unsigned IPA** for sideloading via SideStore, AltStore, or TrollStore.

It keeps the full upstream OpenMinis feature set while adding **concurrent multi-agent group chat**, **per-agent `SOUL / MEMORY / USER` personas**, and **additional built-in skills**.

---

## Download & Install (iOS IPA)

> This repository **publishes iOS IPA builds only**. Download the latest release from GitHub Releases:

- [Download the latest `Minis-Group-unsigned.ipa`](https://github.com/MoeinL/Minis-Group/releases/latest)

### Installation
1. Download `Minis-Group-unsigned.ipa` from the latest release.
2. Sign and install it with **SideStore**, **AltStore**, or **TrollStore**.
3. Unnecessary app extensions (`PlugIns`) are stripped (`com.moein.minisgroup`), so it takes only **1 App slot** on a free Apple ID.

---

## What's Added

- **Up to 10-Agent Concurrent Group Chat**: Accessible directly from the home toolbar (`Group Chat`) or the `Tools` menu. Supports `@name` mentions, parallel streaming responses, and instant stop.
- **Per-Agent Persona Editor**: Each agent maintains its own `SOUL / MEMORY / USER` Markdown tabs. Ships with 3 starter templates and supports creating, editing, and deleting custom agents.
- **Shared Providers & Model Groups**: Reuses the API keys, providers, model groups, and automatic failover (FB) already configured in OpenMinis — no duplicate setup needed.
- **Additional Built-in Skills**: Alongside upstream `skill-creator`, includes **Deep Research (`deep-research`)**, **File Operations (`file-operations`)**, and **Health Plus (`health-plus`)**.

## Upstream OpenMinis Features Included

- **Multi-Protocol & OAuth**: Chat Completions, Responses API, Anthropic Messages, plus API key and OAuth sign-in for OpenAI, Anthropic, Gemini, xAI, Kimi, OpenRouter, Copilot, and more.
- **Local & Network Runtime**: On-device Alpine Linux shell (iSH), multi-tab browser with Cookie/UA controls, embedded Tailscale (`tsnet`), and network mounts.
- **Memory & Skills**: Global and daily memories, plus `SKILL.md` / zip skill import and management.
- **Automated CI Releases**: GitHub Actions builds and publishes unsigned IPAs directly to Releases.

---

## FAQ

- **Why does a chat stay stuck on "Thinking..."?**
  If you route requests through a local on-device proxy (such as `127.0.0.1:3425`), iOS suspends it in the background. Enable **silent audio** or **continuous low-accuracy location** keep-alive in that proxy app.
- **Is `Settings → Soul` the same as my group chat agents?**
  No. Standard 1-on-1 chats use OpenMinis's built-in assistant persona. To talk with your custom agents, open **Group Chat** from the top-right toolbar and `@mention` them.

---

## License & Credits

Licensed under the **GNU General Public License v3.0 (GPL-3.0)**. See [`LICENSE`](./LICENSE).

Upstream project: [OpenMinis/OpenMinis](https://github.com/OpenMinis/OpenMinis).
