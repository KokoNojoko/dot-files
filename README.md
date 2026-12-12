# Koko's Dotfiles

My terminal setup for **macOS** and **WSL**: Zsh, Powerlevel10k, tmux and
Neovim, all themed with Catppuccin Mocha. The configs are managed with
[dotstate](https://dotstate.serkan.dev) profiles, one per machine.

---

## Quick Start

```bash
git clone https://github.com/KokoNojoko/dotfiles.git ~/Documents/dotfiles
cd ~/Documents/dotfiles
./install.sh
```

The installer shows what it will install and asks before doing anything.
Then:

1. Run `~/.local/bin/dotstate`, choose **Local mode**, point it at
   `~/Documents/dotfiles` and pick this machine's profile
2. Restart your terminal
3. Open tmux; its plugins install on first run

Full install output goes to `~/.dotfiles-install.log`.

---

## Profiles

| Folder          | Used by                  | Holds                                                    |
|-----------------|--------------------------|----------------------------------------------------------|
| `Personal-Mac/` | My Mac                   | zsh, p10k, git, Neovim, Ghostty, sketchybar, bottombar, syswatch, AeroSpace |
| `Work-Wsl/`     | My work laptop (WSL)     | zsh (with .NET and WSL bits), p10k, Neovim               |
| `common/`       | Every profile            | oh-my-tmux config (`.tmux.conf.local`)                   |

dotstate links each file into your home folder (for example
`~/.zshrc → ~/Documents/dotfiles/Personal-Mac/.zshrc`), so editing the file
in your home folder edits the repo. Commit and push, then `git pull` on the
other machines. Which files belong to which profile is listed in
`.dotstate-profiles.toml`.

---

## What the installer does

**On macOS** (Homebrew)
- CLI tools from `packages/brew.txt`: Neovim, tmux, fzf, ripgrep, fd, bat,
  delta, btop, yazi, lazygit, lazydocker, lazysql, lazyssh, fastfetch,
  sketchybar, terminal-notifier
- Apps from `packages/brew-cask.txt`: Ghostty
- The bottom bar, a second sketchybar instance started at login
- System watch: checks memory, swap and disk every 5 minutes and alerts
  (notification + red bar icon) when a limit is crossed. Limits are at the top
  of `Personal-Mac/.config/syswatch/syswatch.sh`; after editing them, run
  `~/.config/syswatch/syswatch.sh --install`. `syswatch --status` shows the
  latest readings. In Claude Code, `/sysdiag` (the skill in
  `Personal-Mac/.claude/skills/sysdiag`) explains an alert from that history
- Claude Code hooks (`Personal-Mac/.claude/hooks`, merged into
  `~/.claude/settings.json`): unread syswatch alerts show up when a session
  starts, and a notification comes when Claude finishes, fails or needs you.
  It is skipped only while Ghostty shows that session's tmux window; from
  another tmux window, clicking it switches there. Log:
  `~/.local/state/claude-notify.log`

**On WSL** (Ubuntu or Debian)
- apt packages from `packages/apt.txt`
- Latest Neovim, lazygit, lazydocker, lazysql, lazyssh, yazi and fastfetch
- .NET 10 from Ubuntu (Neovim's C# tools run on it)
- nvm with Node 24 (`.zshrc` loads nvm, so `nvm install` other versions freely)
- win32yank, for clipboard sharing with Windows
- Windows apps from `packages/winget.txt` (GlazeWM, Zebar, Flow Launcher,
  Teams, Claude, Obsidian)
- The MesloLGS NF font, in WSL and for your Windows user (no admin needed;
  sign out and back in once)
- Windows Terminal set to MesloLGS NF and Catppuccin Mocha. The old
  settings are kept as `settings.json.bak-dotfiles`
- A fastfetch config that hides WSL's small read-only system disks, if you
  don't have one yet

**On both**
- Oh-My-Zsh, Powerlevel10k, oh-my-tmux, TPM and the Catppuccin tmux theme
- The zsh plugins `.zshrc` uses: zsh-autosuggestions,
  zsh-syntax-highlighting, you-should-use and zsh-bat
- dotstate
- Git: keeps an existing name and email, otherwise asks for them
- zsh as the default shell

To add a tool or app, add it to the matching file in `packages/`.

---

## Shell

- Starts tmux automatically, and runs fastfetch when a new tmux window opens
- On WSL:

| Alias      | Does                               |
|------------|------------------------------------|
| `explorer` | Opens Windows Explorer             |
| `winopen`  | Opens the current folder in Explorer |
| `clip`     | Copies to the Windows clipboard    |
| `cdwin`    | Goes to your Windows home folder   |

## tmux

Prefix is `Ctrl+z`.

| Keys       | Does                          |
|------------|-------------------------------|
| `prefix g` | lazygit popup                 |
| `prefix D` | lazydocker popup              |
| `prefix s` | lazysql popup                 |
| `prefix J` | Session picker (fzf)          |
| `prefix M` | Menu to edit `.zshrc` or the tmux config |

Copying in copy mode goes to the system clipboard (`pbcopy` on macOS,
`clip.exe` on WSL). vim-tmux-navigator moves between tmux and Neovim panes
with the same keys.

## Neovim

LazyVim with Catppuccin Mocha, roslyn.nvim for C#, conform.nvim with
csharpier, and Harpoon 2. Keybindings are in [KEYBINDINGS.md](KEYBINDINGS.md).

---

## Notes

- Secrets aren't tracked: no SSH keys, shell history or work git identity
- To change the prompt, run `p10k configure`
