# Login-shell entry point. Edit ~/.bashrc for PATH, aliases, keys, and prompt
# settings so login and non-login shells use the same definitions.
if [[ -r "$HOME/.bashrc" ]]; then
    . "$HOME/.bashrc"
fi
