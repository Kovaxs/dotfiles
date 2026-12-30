# Shared interactive shell settings (Bash & Zsh, macOS & Linux).

# Let GPG request a passphrase on this terminal.
if [ -t 0 ]; then
    GPG_TTY=$(tty)
    export GPG_TTY
fi

# Shared history location and size (shell-specific options live in .zshrc/.bashrc).
export HISTFILE="$HOME/.histfile"
export HISTSIZE=25000

# Aliases and project shortcuts.
alias l='ls -lhaFS'
alias wl='watch -n 1 ls -lh'
alias v='nvim'
alias genv='printenv | grep -i'
alias countw='find . -type f | xargs wc -w | tail -1'
alias uvj='uv run --with jupyter jupyter lab'
alias uvip='uv run --with jupyter ipython'

[ -d "$HOME/external_brain" ] && alias cdo='cd "$HOME/external_brain"'
[ -d "$HOME/workspace" ] && alias cw='cd "$HOME/workspace"'

# Label SSH sessions in tmux, restoring the window name afterwards.
__ssh_label() {
    [ -n "${TMUX_PANE:-}" ] || return 0
    if [ -n "${1:-}" ]; then
        command tmux set-option -p -t "$TMUX_PANE" @ssh_host "$1" 2>/dev/null
    else
        command tmux set-option -pu -t "$TMUX_PANE" @ssh_host 2>/dev/null
    fi
    command tmux set-option -w -t "$TMUX_PANE" automatic-rename off \; set-option -w -t "$TMUX_PANE" automatic-rename on 2>/dev/null
}

ssh() {
    local host rc
    host=$(command ssh -G "$@" 2>/dev/null | awk '$1 == "host" { print $2; exit }')
    [ -n "$host" ] && __ssh_label "$host"
    command ssh "$@"
    rc=$?
    [ -n "$host" ] && __ssh_label
    return "$rc"
}

# Fuzzy finder and previews, with portable fallbacks.
# Shell-specific clipboard binds and key bindings live in .zshrc and .bashrc.
export BAT_PAGER='less -R'
if command -v fzf >/dev/null 2>&1; then
    for __fd in fd fdfind; do
        command -v "$__fd" >/dev/null 2>&1 || continue
        export FD_OPTIONS='--follow --exclude .git --exclude node_modules'
        export FZF_DEFAULT_COMMAND="$__fd --type f --type l $FD_OPTIONS"
        export FZF_CTRL_T_COMMAND="$__fd $FD_OPTIONS"
        export FZF_ALT_C_COMMAND="$__fd --type d $FD_OPTIONS"
        break
    done

    __preview='head -n 300 -- {}'
    __view='less -f -- {}'
    for __bat in bat batcat; do
        command -v "$__bat" >/dev/null 2>&1 || continue
        __preview="$__bat --style=numbers --color=always --line-range=:300 -- {}"
        __view="$__bat --style=numbers -- {}"
        break
    done

    export FZF_DEFAULT_OPTS="--no-mouse --height 50% --reverse --border --multi --inline-info"
    FZF_DEFAULT_OPTS="$FZF_DEFAULT_OPTS --preview='if file --mime -- {} | grep -q charset=binary; then echo Binary file; else $__preview; fi'"
    FZF_DEFAULT_OPTS="$FZF_DEFAULT_OPTS --preview-window='right:hidden:wrap'"
    FZF_DEFAULT_OPTS="$FZF_DEFAULT_OPTS --bind='f3:execute($__view),f2:toggle-preview,ctrl-d:half-page-down,ctrl-u:half-page-up,ctrl-a:select-all+accept'"
    unset __fd __bat __preview __view
fi
