# Neon CLI One-Click Kit (Windows)

Install, log in, use, and fully remove the Neon CLI (`neonctl`) with **double-clicks only** — no terminal needed.
Neon is a free serverless Postgres (cloud database) service; `neonctl` is the small tool that drives it.

> English ⟶ this file · 한국어 ⟶ [README.md](./README.md)
> The detailed step-by-step guide ([`왕초보_시작_가이드.md`](./왕초보_시작_가이드.md)) is in Korean.

---

## ⚡ Quick start (3 steps)

1. Double-click **`시작하기.bat`** (means "Start Here") in this folder.
2. In the black window, type **`1`** + Enter → install (wait 1–2 min).
3. Type **`2`** + Enter → **`3`** (login) → log in to Neon in the browser. Done.

> Requirements: a **Windows** PC with internet. (No need to pre-install Node.js — the kit handles it.)
> If you got a ZIP, **extract the whole folder** and keep `lib` together.

---

## 🧰 Prerequisites (software you need)

**Required (that's all):**
- **Windows 10 or 11** — PowerShell is built in, **no separate install needed.**
- **Internet connection** — for install and login.
- **A web browser** — for login. The built-in **Edge** is enough (Chrome etc. also fine).

**No need to pre-install (the kit handles it):**
- **Node.js** — if present, the `npm` method is used; if not, the kit installs a **standalone binary (.exe)**. **No pre-install required.**

**Optional (only for specific features):**
- **Node.js 18+** — for `12) quick auto setup (init)` (auto-satisfied if installed via npm).
- **Claude Code** — for `11) AI integration (MCP)`.

**Account:**
- **A Neon account** — free; if you don't have one, you can sign up right from the `3) login` screen.

---

## 📁 Files

| Double-click | What it does | When |
|---|---|---|
| **`시작하기.bat`** (Start Here) | Hub: install / use / self-check / remove | First / when unsure |
| **`INSTALL.bat`** | Install the Neon CLI | Once |
| **`RUN.bat`** | Use menu (login, projects, DB, AI integration) | Daily use |
| **`자가진단.bat`** (Self-check) | Diagnose + **save a report file to Desktop** | When stuck |
| **`UNINSTALL.bat`** | Safe, complete removal | To remove |

> The files in `lib` are the Korean UI used by the buttons above. **Keep the whole folder together.**
> Only double-click `.bat` files; the buttons use the `.ps1` files for you.

---

## 🔧 Install method (auto-selected)

- If **Node.js 18+** is present → `npm i -g neonctl` (easy updates)
- Otherwise → a **standalone binary (.exe)** is downloaded into the kit folder (no Node needed)

The kit records which method was used and handles updates/removal accordingly.

---

## 🖥 Use menu (`RUN.bat`) — 17 features

- **Start/status**: easy explainer · install & status check
- **Login**: login · logout · show account
- **Projects/DB**: list projects · create project · list branches · list databases · get connection string
- **AI**: connect Neon to Claude Code (MCP) · quick auto setup (`init`)
- **Manage**: version · update · help · run a raw command (advanced) · open web console

> Follow the **status line** (`v2.26.1 | login: no`) and the **"recommended next: N)"** hint at the bottom.

### How login (option 3) works
- The kit **prints the login URL (`https://oauth2.neon.tech/...`) and opens the browser for you.**
- If the browser doesn't open, **copy that URL** into your browser. After you log in, it auto-detects success.
- Login uses the browser (OAuth) only. **No passwords or keys are stored in files.**

---

## 🆘 Troubleshooting

1. Run **`자가진단.bat`** → a report is saved to **`Desktop\Neon키트_진단결과.txt`**.
2. If stuck, send that file (or a screenshot) when asking for help.

Common:
- *The black window vanishes instantly* → the `lib` folder must be kept together.
- *Nothing opens after login (3)* → copy the printed login URL into your browser; close any old stuck window first.
- *Windows blocks an "unverified app"* → **More info → Run**.

---

## 🔒 Safety

- The use menu intentionally **excludes destructive (irreversible) commands** like delete.
- Removal is handled only by `UNINSTALL.bat`, and only after you type **`yes`**.
- Removal deletes **only the local tool**. Your cloud databases/projects are never touched.
- Wiping login/config for a "complete removal" is asked separately, one more time.
- The **connection string (option 10)** contains a password — **don't share it.**

---

## 🗑 Complete removal

Double-click `UNINSTALL.bat` → `yes` → (optionally) `yes` to also wipe login/config → done.

---

## 📂 Files & locations (reference)

| What | Location |
|---|---|
| neonctl (npm install) | `%APPDATA%\npm` |
| neonctl (binary install) | `%LOCALAPPDATA%\neon-cli-one-click-kit\bin` |
| Login info | `%USERPROFILE%\.config\neonctl` |
| Diagnostic report | `Desktop\Neon키트_진단결과.txt` |

---

## License

[Apache License 2.0](./LICENSE) — © SoDam AI Studio
