# Dotfiles

Self-contained dotfiles repo with a zero-dependency `setup.sh` linker.

## Layout

- `common/` — Shared across macOS and Linux (`.config/ghostty/`, `.config/shell/`, `.gitconfig`, `.tmux.conf`, `.vimrc`)
- `macos/` — macOS + Zsh (`.zshrc`, `.config/omniwm/`, `.config/rex/`, `.config/swiftbar/`)
- `linux/` — Linux + Bash (`.bashrc`, `.bash_profile`)
- `Brewfile` — macOS Homebrew packages and casks

## Setup

```sh
./setup.sh --dry-run    # preview changes without modifying $HOME
./setup.sh              # link common/ + macos/ (on macOS) or common/ + linux/ (on Linux)
./setup.sh --unlink     # remove symlinks pointing into this repo
```

`setup.sh` only symlinks individual files (never whole directories, so tools like OmniWM don't write generated files into this repo) and automatically backs up any conflicting real files to `*.bak.<timestamp>`.

### Homebrew (macOS)

```sh
brew bundle --file=Brewfile
```
