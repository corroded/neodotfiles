# Works on macOS (Apple Silicon or Intel), Linux and WSL.

# ---------------------------------------------------------------------------
# Platform detection
# ---------------------------------------------------------------------------
case "$OSTYPE" in
  darwin*) export DOT_OS=macos ;;
  linux*)
    if [[ -n "$WSL_DISTRO_NAME" ]] || grep -qi microsoft /proc/version 2>/dev/null; then
      export DOT_OS=wsl
    else
      export DOT_OS=linux
    fi
    ;;
  *) export DOT_OS=unknown ;;
esac

# Repo location: follow the ~/.zshrc symlink back to the repo, so it can live anywhere.
export DOTHOME="${${(%):-%x}:A:h:h}"
[[ -f "$DOTHOME/zsh/aliases.zsh" ]] || export DOTHOME="$HOME/Projects/neodotfiles"

# ---------------------------------------------------------------------------
# PATH and Homebrew (macOS: /opt/homebrew or /usr/local; Linux: linuxbrew, optional)
# ---------------------------------------------------------------------------
typeset -U path PATH
path=("$HOME/.local/bin" "$HOME/bin" $path)

# pi coding agent
[[ -d "$HOME/.pi/agent/bin" ]] && path=("$HOME/.pi/agent/bin" $path)

for _brew in /opt/homebrew/bin/brew /usr/local/bin/brew /home/linuxbrew/.linuxbrew/bin/brew "$HOME/.linuxbrew/bin/brew"; do
  if [[ -x "$_brew" ]]; then
    eval "$("$_brew" shellenv)"
    break
  fi
done
unset _brew

if (( $+commands[brew] )); then
  export HOMEBREW_PREFIX="${HOMEBREW_PREFIX:-$(brew --prefix)}"
  FPATH="$HOMEBREW_PREFIX/share/zsh/site-functions:$FPATH"
  # libpq (pg gem) only when brew has it
  if [[ -d "$HOMEBREW_PREFIX/opt/libpq" ]]; then
    export LDFLAGS="-L$HOMEBREW_PREFIX/opt/libpq/lib"
    export CPPFLAGS="-I$HOMEBREW_PREFIX/opt/libpq/include"
  fi
fi

# asdf: 0.16+ is a single binary that only needs its shims on PATH;
# older versions ship asdf.sh. Support both.
export ASDF_DATA_DIR="${ASDF_DATA_DIR:-$HOME/.asdf}"
path=("$ASDF_DATA_DIR/shims" $path)
for _asdf in "$HOMEBREW_PREFIX/opt/asdf/libexec/asdf.sh" "$HOME/.asdf/asdf.sh"; do
  [[ -f "$_asdf" ]] && { . "$_asdf"; break; }
done
unset _asdf

# nvm (node, npm, and anything installed with npm -g)
export NVM_DIR="$HOME/.nvm"
[[ -s "$NVM_DIR/nvm.sh" ]] && . "$NVM_DIR/nvm.sh"
[[ -s "$NVM_DIR/bash_completion" ]] && . "$NVM_DIR/bash_completion"

export BUNDLER_EDITOR='nvim'
export EDITOR='nvim'
export VISUAL='nvim'

# ---------------------------------------------------------------------------
# oh-my-zsh
# ---------------------------------------------------------------------------
export ZSH="$HOME/.oh-my-zsh"

HYPHEN_INSENSITIVE="true"
zstyle ':omz:update' mode auto
zstyle ':omz:update' frequency 13
ENABLE_CORRECTION="true"
DISABLE_UNTRACKED_FILES_DIRTY="true"
HIST_STAMPS="mm/dd/yyyy"

plugins=(git)
(( $+commands[asdf] )) && plugins+=(asdf)
(( $+commands[fzf] ))  && plugins+=(fzf)

[[ -f "$ZSH/oh-my-zsh.sh" ]] && source "$ZSH/oh-my-zsh.sh"

# ---------------------------------------------------------------------------
# User configuration
# ---------------------------------------------------------------------------
source "$DOTHOME/zsh/aliases.zsh"

(( $+commands[starship] )) && eval "$(starship init zsh)"
(( $+commands[zoxide] ))   && eval "$(zoxide init zsh)"

[[ -f ~/.fzf.zsh ]] && source ~/.fzf.zsh

# Ubuntu/Debian ship fd as `fdfind` (install.sh symlinks it to ~/.local/bin/fd)
export FZF_DEFAULT_COMMAND='fd --type f --strip-cwd-prefix --hidden --follow --exclude .git'

export ERL_AFLAGS="-kernel shell_history enabled -kernel shell_history_file_bytes 1024000"

# Machine-specific overrides that shouldn't be committed
[[ -f ~/.zshrc.local ]] && source ~/.zshrc.local
