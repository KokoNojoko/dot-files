export ZSH="$HOME/.oh-my-zsh"

# Lazy tool commands (fallback if not installed)
command -v lazygit >/dev/null 2>&1 || alias lazygit="echo 'lazygit not installed'"
command -v lazydocker >/dev/null 2>&1 || alias lazydocker="echo 'lazydocker not installed'"
command -v lazysql >/dev/null 2>&1 || alias lazysql="echo 'lazysql not installed'"

ZSH_THEME="powerlevel10k/powerlevel10k"

plugins=(git zsh-autosuggestions zsh-syntax-highlighting you-should-use zsh-bat z)

source $ZSH/oh-my-zsh.sh

# ================================
# Detect OS
# ================================
case "$OSTYPE" in
  darwin*)   export OS_TYPE="mac" ;;
  linux*)
    if grep -qi microsoft /proc/version 2>/dev/null; then
      export OS_TYPE="wsl"
    else
      export OS_TYPE="linux"
    fi
    ;;
  *) export OS_TYPE="unknown" ;;
esac

# ================================
# Common Aliases
# ================================
alias zshconfig="nvim ~/.zshrc"
alias tmuxconfig="nvim ~/.tmux.conf.local"
alias zshreload="source ~/.zshrc"
alias ohmyzsh="nvim ~/.oh-my-zsh"
alias nvimconfig="nvim ~/.config/nvim"
alias lg="lazygit"
alias ld="lazydocker"
alias cs="./scripts/cs"
alias hris="~/Documents/company-suite/"

# Navigation shortcuts
alias ..="cd .."
alias ...="cd ../.."
alias ....="cd ../../.."

# Better ls
alias ll="ls -lah"
alias la="ls -A"
alias l="ls -CF"

# ================================
# OS-Specific Configuration
# ================================
if [[ "$OS_TYPE" == "mac" ]]; then
    # macOS-specific aliases
    alias ghosttycfg='nvim "$HOME/Library/Application Support/com.mitchellh.ghostty/config"'

    # .NET (macOS path)
    export DOTNET_ROOT="/usr/local/share/dotnet"
    export PATH="$DOTNET_ROOT:$PATH"
fi

if [[ "$OS_TYPE" == "wsl" ]]; then
    # WSL-specific aliases
    alias explorer="explorer.exe"
    alias open="explorer.exe"
    alias clip="clip.exe"
    alias pwsh="powershell.exe"

    # Open current directory in Windows Explorer
    alias winopen='explorer.exe $(wslpath -w .)'

    # .NET: Ubuntu's SDK is in /usr/lib/dotnet. An SDK Ubuntu doesn't have
    # (one a project pins, say) goes in ~/.dotnet via dotnet-install.sh, and
    # then comes first, with /usr/lib/dotnet still on PATH after it.
    if [[ -x "$HOME/.dotnet/dotnet" ]]; then
        export DOTNET_ROOT="$HOME/.dotnet"
        export PATH="$HOME/.dotnet:$HOME/.dotnet/tools:/usr/lib/dotnet:$PATH"
    else
        export DOTNET_ROOT="/usr/lib/dotnet"
        export PATH="/usr/lib/dotnet:$HOME/.dotnet/tools:$PATH"
    fi

    # Fix interop for some WSL setups
    export WSL_INTEROP_PATH="/run/WSL"

    # Sessions started through `login` (systemd) lose the Windows PATH; restore it
    for _winpath in \
        "/mnt/c/WINDOWS/system32" "/mnt/c/WINDOWS" "/mnt/c/WINDOWS/System32/Wbem" \
        "/mnt/c/WINDOWS/System32/WindowsPowerShell/v1.0/" "/mnt/c/WINDOWS/System32/OpenSSH/" \
        "/mnt/c/Program Files/WSL/" "/mnt/c/Program Files/glzr.io/GlazeWM/cli" \
        "/mnt/c/Program Files/glzr.io/Zebar/" \
        "/mnt/c/Users/boikobetso.nojoko/AppData/Local/Microsoft/WindowsApps"; do
        [[ -d "$_winpath" && ":$PATH:" != *":$_winpath:"* ]] && PATH="$PATH:$_winpath"
    done
    unset _winpath

    # Windows home directory shortcut
    export WINHOME="/mnt/c/Users/$(cmd.exe /c 'echo %USERNAME%' 2>/dev/null | tr -d '\r')"
    alias cdwin='cd "$WINHOME"'

    # Point ssh-add (and anything else that reads SSH_AUTH_SOCK) at the systemd ssh-agent
    [[ -z "$SSH_AUTH_SOCK" && -S "$XDG_RUNTIME_DIR/openssh_agent" ]] && export SSH_AUTH_SOCK="$XDG_RUNTIME_DIR/openssh_agent"
fi

if [[ "$OS_TYPE" == "linux" ]]; then
    # Native Linux config
    export DOTNET_ROOT="/usr/lib/dotnet"
    export PATH="$DOTNET_ROOT:$HOME/.dotnet/tools:$PATH"
fi

# ================================
# Path additions
# ================================
# Add local bin to PATH
export PATH="$HOME/.local/bin:$PATH"

# Neovim from /opt (for Linux appimage install)
[[ -d "/opt/nvim-linux64/bin" ]] && export PATH="/opt/nvim-linux64/bin:$PATH"

# ================================
# Node (nvm)
# ================================
# Loads nvm, which puts its default Node on PATH. Only where nvm lives in
# ~/.nvm (WSL; install.sh sets it up). The Mac's Node comes from elsewhere.
export NVM_DIR="$HOME/.nvm"
[[ -s "$NVM_DIR/nvm.sh" ]] && source "$NVM_DIR/nvm.sh"

# ================================
# Powerlevel10k
# ================================
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

# ================================
# Fastfetch on shell start (only in new tmux sessions)
# ================================
if command -v fastfetch &> /dev/null && [[ -n "$TMUX" ]] && [[ $(tmux display-message -p '#{window_panes}') -eq 1 ]] && [[ $(tmux display-message -p '#{pane_index}') -eq 1 ]]; then
  fastfetch
fi

# ================================
# Auto-start tmux
# ================================
if command -v tmux &> /dev/null && [ -z "$TMUX" ]; then
  tmux new-session || echo "tmux failed, continuing in shell"
fi
