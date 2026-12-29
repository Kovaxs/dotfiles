# Shared shell environment and PATH (Bash & Zsh, macOS & Linux).

export EDITOR=nvim

if [ -r /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh ]; then
    . /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
fi

__path_prepend() {
    [ -d "$1" ] || return 0
    case ":$PATH:" in
        *":$1:"*) ;;
        *) export PATH="$1${PATH:+:$PATH}" ;;
    esac
}

__path_prepend /usr/local/go/bin
export BUN_INSTALL="${BUN_INSTALL:-$HOME/.bun}"
for __bin in \
    "$HOME/.lmstudio/bin" \
    "$HOME/.opencode/bin" \
    "$HOME/.cargo/bin" \
    "$HOME/.local/bin" \
    "$HOME/.atuin/bin" \
    "$HOME/.elan/bin" \
    "$BUN_INSTALL/bin" \
    "$HOME/.pixi/bin"; do
    __path_prepend "$__bin"
done
unset __bin
unset -f __path_prepend
