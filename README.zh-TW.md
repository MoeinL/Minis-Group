# Minis Group

[简体中文](./README.md) | **繁體中文** | [English](./README.en.md)

[![License: GPLv3](https://img.shields.io/badge/License-GPLv3-blue.svg)](./LICENSE)
[![Platform: iOS](https://img.shields.io/badge/Platform-iOS-lightgrey.svg)](https://github.com/MoeinL/Minis-Group/releases/latest)
[![Release: IPA](https://img.shields.io/badge/Release-IPA-success.svg)](https://github.com/MoeinL/Minis-Group/releases/latest)

**Minis Group** 是基於開源專案 [OpenMinis](https://github.com/OpenMinis/OpenMinis) 的 iOS 分支版本，以 **無簽名 IPA** 形式發布（支援 SideStore / AltStore / TrollStore 等自簽安裝）。

完整保留原版全部功能，並重點新增了 **多智能體併發群聊**、**獨立三欄角色人格（SOUL / MEMORY / USER）** 與 **內建常用技能**。

---

## 下載安裝（iOS IPA）

> 本倉庫**僅發布 iOS IPA 安裝包**，請前往 Releases 頁面取得最新版本：

- [前往 Releases 下載最新 `Minis-Group-unsigned.ipa`](https://github.com/MoeinL/Minis-Group/releases/latest)

### 安裝說明
1. 下載最新的 `Minis-Group-unsigned.ipa`。
2. 使用 **SideStore / AltStore / TrollStore** 等工具簽名並安裝。
3. 本包已移除非必要的擴充功能（`PlugIns`），Bundle ID 為 `com.moein.minisgroup`，免費 Apple ID 簽名只佔 **1 個 App 名額**。

---

## 新增功能（相較原版）

- **最多 10 人併發群聊**：首頁頂欄新增 **群聊** 入口（`Tools` 選單內亦可進入），支援 `@角色名` 指定點名、全員併發串流回覆與隨時停止生成。
- **獨立角色人格編輯**：每個角色擁有獨立的 `SOUL / MEMORY / USER` 三欄 Markdown，內建「架構師 / 程式碼手 / 快查」3 個範本，可自由新增、編輯與刪除。
- **直接共用現有服務商與模型分組**：群聊與角色直接共用 OpenMinis 中已設定的 API Key、服務商、模型分組及自動故障轉移（FB），無須重複填寫 Key。
- **內建常用技能**：除了原版自帶的 `skill-creator` 外，額外內建 **深度研究 (`deep-research`)**、**檔案操作 (`file-operations`)** 與 **健康 Plus (`health-plus`)**。

## 保留的原版核心能力

- **全協議與官方登入**：支援 Chat Completions / Responses API / Anthropic Messages，以及 OpenAI、Anthropic、Gemini、xAI、Kimi、OpenRouter、Copilot 等 API Key 與 OAuth 登入。
- **本機與網路環境**：內建 Alpine Linux 終端機（iSH）、多分頁瀏覽器與 Cookie/UA 管理、Tailscale（`tsnet`）及網路掛載。
- **記憶與技能系統**：全域與按日記憶、Skills 匯入與管理（支援 `SKILL.md` / zip 套件）。
- **自動化建置**：GitHub Actions 自動建置並發布無簽名 IPA 至 Releases。

---

## 常見問題

- **為什麼請求一直顯示「正在思考…」？**
  若你使用手機本機轉發服務（如 `127.0.0.1:3425`），切到背景後 iOS 會暫停該服務，請在轉發工具中開啟 **靜音循環播放** 或 **持續低精度定位**。
- **一般單聊裡的 `Settings → Soul` 是群聊角色嗎？**
  不是。一般單聊使用 OpenMinis 原生主助手人格；若要呼叫群聊中設定的角色，請從首頁右上角進入 **群聊** 並 `@角色名`。

---

## 開源授權與致謝

本專案遵循 **GNU General Public License v3.0 (GPL-3.0)** 開源授權，詳見 [`LICENSE`](./LICENSE)。

上游原專案：[OpenMinis/OpenMinis](https://github.com/OpenMinis/OpenMinis)。
