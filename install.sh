#!/usr/bin/env bash
# Sets up the dotfiles on macOS, Linux or WSL.
#
#   ./install.sh             link the dotfiles (existing files are backed up)
#   ./install.sh --packages  also install zsh, nvim, starship, asdf, fzf, ... first
#
# Safe to re-run.
set -euo pipefail

DOTHOME="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"

case "$(uname -s)" in
  Darwin) OS=macos ;;
  Linux)  if grep -qi microsoft /proc/version 2>/dev/null; then OS=wsl; else OS=linux; fi ;;
  *) echo "Unsupported OS: $(uname -s)" >&2; exit 1 ;;
esac

say() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
has() { command -v "$1" >/dev/null 2>&1; }

# link <file in repo> <destination>
link() {
  local src="$DOTHOME/$1" dest="$2"
  mkdir -p "$(dirname "$dest")"
  if [ -L "$dest" ] && [ "$(readlink "$dest")" = "$src" ]; then
    return
  fi
  if [ -e "$dest" ] || [ -L "$dest" ]; then
    mkdir -p "$BACKUP"
    mv "$dest" "$BACKUP/"
    echo "    backed up $dest -> $BACKUP/"
  fi
  ln -s "$src" "$dest"
  echo "    $dest -> $src"
}

install_packages_macos() {
  has brew || /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  eval "$(/opt/homebrew/bin/brew shellenv 2>/dev/null || /usr/local/bin/brew shellenv)"
  brew bundle --file="$DOTHOME/Brewfile"
}

install_packages_linux() {
  local wanted=(
    zsh neovim git curl unzip build-essential
    fzf ripgrep fd-find bat zoxide git-delta jq direnv
    # ruby/erlang build deps (the Brewfile's openssl, readline, libyaml, ...)
    autoconf automake libtool libssl-dev libreadline-dev libyaml-dev
    libffi-dev zlib1g-dev libxslt1-dev libpq-dev
  )
  [ -n "${WAYLAND_DISPLAY:-}" ] && wanted+=(wl-clipboard) || wanted+=(xclip)
  [ "$OS" = wsl ] && wanted+=(wslu)

  say "apt packages"
  sudo apt-get update -qq
  # Skip anything this release doesn't have rather than failing the whole install
  local available=()
  for p in "${wanted[@]}"; do
    apt-cache show "$p" >/dev/null 2>&1 && available+=("$p") || echo "    (skipping $p: not in apt)"
  done
  sudo apt-get install -y "${available[@]}"

  mkdir -p "$HOME/.local/bin"
  # Debian/Ubuntu rename these; fzf and scripts expect the real names
  has fdfind && ! has fd  && ln -sf "$(command -v fdfind)" "$HOME/.local/bin/fd"
  has batcat && ! has bat && ln -sf "$(command -v batcat)" "$HOME/.local/bin/bat"

  if ! has starship; then
    say "starship"
    curl -fsSL https://starship.rs/install.sh | sh -s -- --yes --bin-dir "$HOME/.local/bin"
  fi

  if ! has asdf; then
    say "asdf"
    local tag arch
    tag=$(curl -fsSLI -o /dev/null -w '%{url_effective}' https://github.com/asdf-vm/asdf/releases/latest | sed 's#.*/##')
    case "$(uname -m)" in x86_64) arch=amd64 ;; aarch64|arm64) arch=arm64 ;; esac
    curl -fsSL "https://github.com/asdf-vm/asdf/releases/download/$tag/asdf-$tag-linux-$arch.tar.gz" |
      tar -xz -C "$HOME/.local/bin" asdf
  fi

  install_fira_code_linux
}

install_fira_code_linux() {
  if [ "$OS" = wsl ]; then
    echo "    Fonts: install 'FiraCode Nerd Font' on the Windows side (https://www.nerdfonts.com/font-downloads)"
    echo "           and pick it in Herdr / Windows Terminal. Linux fonts aren't used by Windows apps."
  fi
  # Still useful under WSL for Linux GUI apps (Herdr, Ghostty) running via WSLg
  if ! fc-list 2>/dev/null | grep -qi 'FiraCode Nerd Font'; then
    say "FiraCode Nerd Font"
    local dir="$HOME/.local/share/fonts/FiraCode"
    mkdir -p "$dir"
    curl -fsSL https://github.com/ryanoasis/nerd-fonts/releases/latest/download/FiraCode.tar.xz | tar -xJ -C "$dir"
    if has fc-cache; then fc-cache -f "$dir" >/dev/null; fi
  fi
}

install_common() {
  if [ ! -d "$HOME/.oh-my-zsh" ]; then
    say "oh-my-zsh"
    RUNZSH=no CHSH=no KEEP_ZSHRC=yes sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
  fi

  local plug="${XDG_DATA_HOME:-$HOME/.local/share}/nvim/site/autoload/plug.vim"
  if [ ! -f "$plug" ]; then
    say "vim-plug"
    curl -fsSLo "$plug" --create-dirs https://raw.githubusercontent.com/junegunn/vim-plug/master/plug.vim
  fi

  if [ "$(basename "${SHELL:-}")" != zsh ] && has zsh; then
    say "default shell -> zsh"
    chsh -s "$(command -v zsh)" || echo "    run: chsh -s $(command -v zsh)"
  fi
}

link_dotfiles() {
  say "linking dotfiles ($OS)"
  link zsh/.zshrc              "$HOME/.zshrc"
  link git/.gitconfig          "$HOME/.gitconfig"
  link git/.gitignore_global   "$HOME/.gitignore_global"
  link git/.gitattributes      "$HOME/.gitattributes"
  link vim/init.vim            "$CONFIG/nvim/init.vim"
  link config/starship.toml    "$CONFIG/starship.toml"
  link ghostty/config          "$CONFIG/ghostty/config"
  link ghostty/themes/neodotfiles-solarized "$CONFIG/ghostty/themes/neodotfiles-solarized"
  link .asdfrc                 "$HOME/.asdfrc"
  link .gemrc                  "$HOME/.gemrc"
  [ "$OS" = macos ] && link kitty "$CONFIG/kitty"

  # WSL: borrow Windows' Git Credential Manager so pushes use your Windows login
  if [ "$OS" = wsl ] && ! git config -f "$HOME/.gitconfig.local" --get credential.helper >/dev/null 2>&1; then
    local gcm
    for gcm in "/mnt/c/Program Files/Git/mingw64/bin/git-credential-manager.exe" \
               "/mnt/c/Program Files/Git/mingw64/libexec/git-core/git-credential-manager.exe"; do
      if [ -f "$gcm" ]; then
        git config -f "$HOME/.gitconfig.local" credential.helper "\"$gcm\""
        echo "    ~/.gitconfig.local: credential.helper -> Windows Git Credential Manager"
        break
      fi
    done
  fi
}

if [ "${1:-}" = --packages ]; then
  if [ "$OS" = macos ]; then install_packages_macos; else install_packages_linux; fi
  install_common
fi
link_dotfiles

say "done. Open a new terminal (nvim installs its plugins on first start)."
