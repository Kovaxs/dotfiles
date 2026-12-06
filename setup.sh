#!/bin/bash

# The directory where the Git repository will be cloned
DOTFILES_DIR="$HOME/dotfiles"

mkdir -p "$HOME/.config/ghostty" "$HOME/.config/wezterm"

# Creating symbolic links
# ln -sf "$DOTFILES_DIR/.alacritty.toml" "$HOME/.config/alacritty/.alacritty.toml"
ln -sf "$DOTFILES_DIR/.bash_profile" "$HOME/.bash_profile"
ln -sf "$DOTFILES_DIR/.bashrc" "$HOME/.bashrc"
ln -sf "$DOTFILES_DIR/.zshrc" "$HOME/.zshrc"
ln -sf "$DOTFILES_DIR/.condarc" "$HOME/.condarc"
ln -sf "$DOTFILES_DIR/.gitconfig" "$HOME/.gitconfig"
ln -sf "$DOTFILES_DIR/.tmux.conf" "$HOME/.tmux.conf"
ln -sf "$DOTFILES_DIR/.vimrc" "$HOME/.vimrc"
ln -sf "$DOTFILES_DIR/themes" "$HOME/.config/kitty/themes"
ln -sf "$DOTFILES_DIR/.alacritty.toml" "$HOME/.alacritty.toml"
ln -sf "$DOTFILES_DIR/themes/gruvbox_dark.toml" "$HOME/.config/alacritty/themes/themes/gruvbox_dark.toml"
ln -sf "$DOTFILES_DIR/.config/ghostty/config" "$HOME/.config/ghostty/config"
ln -sf "$DOTFILES_DIR/.config/wezterm/wezterm.lua" "$HOME/.config/wezterm/wezterm.lua"

echo "All dotfiles have been linked."
