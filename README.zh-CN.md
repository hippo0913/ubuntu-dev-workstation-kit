# ubuntu-dev-workstation-kit

[![Tests](https://github.com/hippo0913/ubuntu-dev-workstation-kit/actions/workflows/test.yml/badge.svg)](https://github.com/hippo0913/ubuntu-dev-workstation-kit/actions/workflows/test.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

**面向 Ubuntu 22.04 / 24.04 LTS 的模块化暗色毛玻璃工作站与经典 Vim 9（`vimplus`）+ Catppuccin Mocha 全链路配置套件。**

所有模块支持先演练（`--dry-run`）、按需单选（如 `--only vim9-frosted`），每次写入前自动落盘时间戳快照，随时一行 `./apply.sh --restore` 无损回滚。

[English](README.md) · [简体中文](README.zh-CN.md) · [完整 8 篇实战专栏](https://hippo0913.com/2026/12/03/linux-tools/ubuntu-gnome/ubuntu-gnome-series-index/?utm_source=github&utm_medium=readme_zh&utm_campaign=ubuntu-dev-workstation-kit)

![Ubuntu 22.04 / 24.04 暗色磨砂玻璃开发工作站全景](docs/assets/00-desktop-hero.webp)

---

## 解决哪 4 个常见痛点？

1. **Nautilus 与 Nemo 透明度不一致 + 模糊误伤浏览器**：开 *Blur my Shell* 全局模糊会把 Chrome 和 IDE 一起降透；单栏 Nautilus（`Depth: 32`）与双栏 Nemo（`Depth: 24`）叠加主题半透明底色后会明显色差。
2. **Ubuntu 下 `fontconfig` 写了 `<alias>` 却不生效**：系统级 `/etc/fonts/conf.d/64-language-selector-prefer.conf` 会静默压过用户层弱绑定，导致字体回落到 `Noto Sans CJK` / `DejaVu`。
3. **不想迁 Neovim，也想给经典 Vim 9 + `vimplus` 用上现代暗色毛玻璃**：不动 `~/.vimplus/.vimrc` 本体，仅靠 3 个用户层文件就能搞定 Catppuccin Mocha 透底 + `#1e1e2e` 圆角实底 `coc.nvim` 浮窗 + Vim 9 原生缩进线 + 真 Buffer 级 `>2MB` 大文件秒开保护（实测冷启动 ~131ms）。
4. **跨框架视觉割裂**：GTK、Qt5、Chrome、VS Code / Cursor、`tmux`、`git-delta`、`bat`、`fzf` 各用各的配色与字体，切窗口观感割裂。

---

## 4 个独立模块（按需启用，互不绑架）

| 模块 | 目录 | 核心内容与排坑解法 | 完整原理解析 |
| :--- | :--- | :--- | :--- |
| **`gnome-blur`** | `modules/gnome-blur/` | *Blur my Shell* 精准白名单（自动适配 22.04 v47 / 24.04 v78）、GTK3/GTK4 Nautilus 实底 CSS 修复（安全解绑软链不动主题本体）、零后台 CPU 的 24h XML 动态壁纸，另附美观/性能可选开关 `--low-gpu`（`hacks-level=1` 省一半 GPU）与 `--enable-mem-guard`（X11 锁屏/空闲无感内存守护） | [毛玻璃排坑 →](https://hippo0913.com/2026/12/03/linux-tools/ubuntu-gnome/01-dark-frosted-glass-and-file-manager-blur/?utm_source=github&utm_medium=readme_zh&utm_campaign=ubuntu-dev-workstation-kit) · [卡顿与内存守护 →](https://hippo0913.com/2026/04/02/linux-tools/gnome-setup/?utm_source=github&utm_medium=readme_zh&utm_campaign=ubuntu-dev-workstation-kit) |
| **`fonts-ime`** | `modules/fonts-ime/` | `binding="strong"` 强绑定 `fonts.conf`（`Inter` + `HarmonyOS Sans SC` + `Sarasa Term SC Nerd`，并保护 `Noto Color Emoji` 彩色点阵）+ Fcitx5 暗色主题与热键模板 | [查看长文 →](https://hippo0913.com/2026/12/03/linux-tools/ubuntu-gnome/02-fonts-fontconfig-fcitx5-and-shortcuts/?utm_source=github&utm_medium=readme_zh&utm_campaign=ubuntu-dev-workstation-kit) |
| **`vim9-frosted`** | `modules/vim9-frosted/` | 零侵入三文件改造经典 Vim 9 + `vimplus`：Catppuccin Mocha 分层透底、圆角深色实底 `coc.nvim` 浮窗、原生 `leadmultispace` 缩进线与 Buffer 级 `>2MB` 大文件防卡死钩子 | [查看长文 →](https://hippo0913.com/2026/12/04/linux-tools/ubuntu-gnome/05-vim9-vimplus-frosted-glass-and-performance/?utm_source=github&utm_medium=readme_zh&utm_campaign=ubuntu-dev-workstation-kit) |
| **`dev-tools-theme`** | `modules/dev-tools-theme/` | 零插件 Catppuccin Mocha `tmux` 胶囊状态栏（真彩 + 波浪线透传 + xclip/OSC 52）、`qt5ct` 圆角 QSS、带进程防覆写门禁与 `--restore` 的 Chrome 暗色脚本，以及 `bat`/`fastfetch`/VS Code/Cursor/`git-delta`/`fzf`/Typora 片段 | [Qt5 与 Chrome →](https://hippo0913.com/2026/12/03/linux-tools/ubuntu-gnome/03-terminal-qt5-editors-and-chrome-unification/?utm_source=github&utm_medium=readme_zh&utm_campaign=ubuntu-dev-workstation-kit) · [tmux 与效率链 →](https://hippo0913.com/2026/12/04/linux-tools/ubuntu-gnome/06-dev-tools-unification-vscode-tmux-delta-fzf-typora/?utm_source=github&utm_medium=readme_zh&utm_campaign=ubuntu-dev-workstation-kit) |

### 实机效果预览

| 经典 Vim 9 + `vimplus`（Catppuccin Mocha 毛玻璃） | `coc.nvim` 圆角深色实底悬浮文档 |
| :---: | :---: |
| ![Vim 9 + vimplus 暗色毛玻璃实机效果](docs/assets/05-vim9-overview.webp) | ![coc.nvim 悬浮文档圆角深色实底浮窗实机效果](docs/assets/05-vim9-coc-hover.webp) |

| Nautilus 与 Nemo 透明度统一前后对比 | 零插件 `tmux` 胶囊状态栏 + `git-delta` + `bat` |
| :---: | :---: |
| ![Nautilus 与 Nemo 透明度统一前后对比](docs/assets/01-nautilus-vs-nemo-before-after.webp) | ![tmux 零插件胶囊状态栏与 git-delta 彩色 diff](docs/assets/06-devtools-tmux-delta.webp) |

---

## 边界与前置说明

- **零 `sudo`、仅写配置**：`./apply.sh` 只修改 `$HOME` 下的用户层配置文件（写前自动备份、随时 `--restore`），绝不执行 `sudo`，也不会偷偷帮你 `apt install` 系统包。
- **按模块按需预装**：`gnome-blur` 对应 GNOME + *Blur my Shell* + `Fluent-round-Dark`；`fonts-ime` 对应 `Inter` / `HarmonyOS Sans SC` / `Sarasa Term SC Nerd` 字体与 `fcitx5`；`vim9-frosted` 对应 Vim 9 + `vimplus` + `coc.nvim`；`dev-tools-theme` 对应 `tmux`、`bat`、`fastfetch`、`qt5ct` 与 Chrome。

## 快速上手

```bash
git clone https://github.com/hippo0913/ubuntu-dev-workstation-kit.git
cd ubuntu-dev-workstation-kit

# 1. 查看 4 个模块及目标文件路径
./apply.sh --list

# 2. 先演练预览（绝不写入任何文件）
./apply.sh --dry-run

# 3. 按需只装单个模块（例如只装经典 Vim 9 暗色毛玻璃与大文件防卡死）
./apply.sh --only vim9-frosted

# 或安装全部 4 个模块（追加 --apply-dconf 同步写入 GNOME / Blur my Shell 参数）
./apply.sh --apply-dconf

# gnome-blur 美观与性能取舍（Ubuntu 22.04 / X11 + NVIDIA）：
# - 保完整毛玻璃（hacks-level=3）+ 开启每小时锁屏/空闲无感内存守护（仅 X11）：
./apply.sh --only gnome-blur --apply-dconf --enable-mem-guard
# - 或保留应用模糊同时切到 hacks-level=1，省约一半 GPU 占用：
./apply.sh --only gnome-blur --apply-dconf --low-gpu
```

### 一键无损回滚

每次执行都会自动在 `~/.local/share/ubuntu-dev-workstation-kit/backups/` 生成带 `manifest.tsv` 的快照：

```bash
./apply.sh --restore
```

### 运行自动化自测

纯 Python 3 标准库，在临时隔离的 `$HOME` 目录中完整验证 XML/JSON 合法性、`--dry-run` 零写入、标记块幂等更新、GTK4 软链安全解绑、Chrome 原子更新回滚与 `--restore` 完整还原：

```bash
python3 -m unittest discover -s tests -v
```

---

## 延伸阅读

完整 8 篇实测教程（含 GRUB / Plymouth / GDM 启动闭环与 2 篇排障速查）与 8 语种版本持续维护在 **[小河马的博客](https://hippo0913.com/?utm_source=github&utm_medium=readme_zh&utm_campaign=ubuntu-dev-workstation-kit)**：

- [Ubuntu 开发工作站搭建实战 · 目录](https://hippo0913.com/2026/12/03/linux-tools/ubuntu-gnome/ubuntu-gnome-series-index/?utm_source=github&utm_medium=readme_zh&utm_campaign=ubuntu-dev-workstation-kit)
- [不迁 Neovim：零侵入把经典 Vim 9 + vimplus 改造成现代暗色毛玻璃编辑器](https://hippo0913.com/2026/12/04/linux-tools/ubuntu-gnome/05-vim9-vimplus-frosted-glass-and-performance/?utm_source=github&utm_medium=readme_zh&utm_campaign=ubuntu-dev-workstation-kit)
- [Vim 9 + vimplus 升级与排坑速查](https://hippo0913.com/2026/12/09/linux-tools/ubuntu-gnome/07-vim9-vimplus-troubleshooting-cheatsheet/?utm_source=github&utm_medium=readme_zh&utm_campaign=ubuntu-dev-workstation-kit) · [Ubuntu Fcitx5 中文输入法排坑速查](https://hippo0913.com/2026/12/10/linux-tools/ubuntu-gnome/08-fcitx5-chinese-ime-troubleshooting-cheatsheet/?utm_source=github&utm_medium=readme_zh&utm_campaign=ubuntu-dev-workstation-kit)
- [配套开源仓库 `agy-multi-session-kit`](https://github.com/hippo0913/agy-multi-session-kit) — Google Antigravity（`agy` CLI）零依赖多会话工程化套件
- [配套开源仓库 `agent-harness-starter`](https://github.com/hippo0913/agent-harness-starter) — 零依赖 AI 编程代理 4 层工程化硬护栏脚手架

## License

[MIT](LICENSE)
