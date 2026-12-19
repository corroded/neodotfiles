# neodotfiles

zsh (oh-my-zsh + starship), git, neovim and Ghostty config for macOS, Linux and WSL.

```sh
git clone https://github.com/corroded/neodotfiles ~/Projects/neodotfiles
cd ~/Projects/neodotfiles
./install.sh --packages   # first time: installs tools, then links
./install.sh              # later: just (re)link
```

Then open a new terminal. The first time nvim starts, it installs its plugins.

- Existing files are moved to `~/.dotfiles-backup/<timestamp>/`.
- Machine-specific settings go in `~/.zshrc.local` and `~/.gitconfig.local` (not committed).
- macOS packages come from `Brewfile`; Linux/WSL use apt plus the starship, asdf and Nerd Font release downloads.
- `pbcopy`, `pbpaste` and `open` work on Linux/WSL too (see `zsh/aliases.zsh`).
- `.zshrc` sets up Homebrew, asdf, nvm and the pi agent only where they're installed.
- `ghostty/` holds the old kitty setup (FiraCode Nerd Font, Solarized) ported to Ghostty. kitty's config is only linked on macOS.
- On WSL, install FiraCode Nerd Font on Windows as well, for Windows-side terminals.
