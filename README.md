# Minis Group

**简体中文** | [繁體中文](./README.zh-TW.md) | [English](./README.en.md)

[![License: GPLv3](https://img.shields.io/badge/License-GPLv3-blue.svg)](./LICENSE)
[![Platform: iOS](https://img.shields.io/badge/Platform-iOS-lightgrey.svg)](https://github.com/MoeinL/Minis-Group/releases/latest)
[![Release: IPA](https://img.shields.io/badge/Release-IPA-success.svg)](https://github.com/MoeinL/Minis-Group/releases/latest)

**Minis Group** 是基于开源项目 [OpenMinis](https://github.com/OpenMinis/OpenMinis) 的 iOS 分支版本，以 **无签名 IPA** 形式发布（支持 SideStore / AltStore / TrollStore / 巨魔等自签安装）。

完整保留原版全部能力，并重点新增了 **多智能体并发群聊**、**独立三栏角色人格（SOUL / MEMORY / USER）** 以及 **内置常用技能**。

---

## 下载安装（iOS IPA）

> 本仓库**仅发布 iOS IPA 安装包**，请前往 Releases 页面获取最新版本：

- [前往 Releases 下载最新 `Minis-Group-unsigned.ipa`](https://github.com/MoeinL/Minis-Group/releases/latest)

### 安装说明
1. 下载最新的 `Minis-Group-unsigned.ipa`。
2. 使用 **SideStore / AltStore / TrollStore** 等工具签名并安装。
3. 本包已剥离非必要的扩展（`PlugIns`），Bundle ID 为 `com.moein.minisgroup`，免费 Apple ID 签名只占 **1 个 App 名额**。

---

## 新增功能（相比原版）

- **最多 10 人并发群聊**：首页顶栏新增 **群聊** 入口（`Tools` 菜单内也可进入），支持 `@角色名` 定向点名、全员并发流式回复与随时停止生成。
- **独立角色人格编辑**：每个角色拥有独立的 `SOUL / MEMORY / USER` 三栏 Markdown，内置「架构师 / 代码手 / 快查」3 个开箱即用模板，可自由新增、编辑与删除。
- **直接复用现有服务商与模型分组**：群聊与角色自动复用 OpenMinis 中已配置好的 API Key、服务商、模型分组及自动故障转移（FB），无需重复填写 Key。
- **内置常用技能**：除原版自带的 `skill-creator` 外，额外内置 **深度研究 (`deep-research`)**、**檔案操作 (`file-operations`)** 与 **健康 Plus (`health-plus`)**。

## 保留的原版核心能力

- **全协议与官方登录**：支持 Chat Completions / Responses API / Anthropic Messages 及 OpenAI、Anthropic、Gemini、xAI、Kimi、OpenRouter、Copilot 等 API Key 与 OAuth 登录。
- **本地与网络环境**：内置 Alpine Linux 终端（iSH）、多标签浏览器与 Cookie/UA 管理、Tailscale（`tsnet`）及网络挂载。
- **记忆与技能系统**：全局与按天记忆、Skills 导入与管理（支持 `SKILL.md` / zip 包）。
- **自动化构建**：GitHub Actions 自动构建并发布无签名 IPA 至 Releases。

---

## 常见问题

- **为什么请求一直显示「正在思考…」？**
  如果你使用的是手机本地转发服务（如 `127.0.0.1:3425`），切到后台后 iOS 会挂起该服务，请在转发工具里开启 **静音音频保活** 或 **持续低精度定位**。
- **普通单聊里的 `Settings → Soul` 是群聊角色吗？**
  不是。普通单聊使用 OpenMinis 原生主助手人格；要调用群聊中设置的角色，请从首页右上角进入 **群聊** 并 `@角色名`。

---

## 开源协议与致谢

本项目遵循 **GNU General Public License v3.0 (GPL-3.0)** 开源协议，详见 [`LICENSE`](./LICENSE)。

上游原项目：[OpenMinis/OpenMinis](https://github.com/OpenMinis/OpenMinis)。
