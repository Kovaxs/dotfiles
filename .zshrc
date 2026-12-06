# Zsh settings, kept in line with ~/dotfiles/.bashrc.
export EDITOR=nvim

# Prefer native Homebrew and avoid duplicate Homebrew path entries.
if [[ $OSTYPE == darwin* && -x /opt/homebrew/bin/brew ]]; then
    [[ ${HOMEBREW_PREFIX:-} == /opt/homebrew ]] || eval "$(/opt/homebrew/bin/brew shellenv zsh)"
    for __bin in /Library/TeX/texbin /opt/homebrew/sbin /opt/homebrew/bin; do
        [[ -d $__bin ]] && path=($__bin ${path:#$__bin})
    done
elif [[ -z ${HOMEBREW_PREFIX:-} ]]; then
    __brew=$(whence -p brew)
    if [[ -z $__brew ]]; then
        case $OSTYPE in
            darwin*) __brew=/opt/homebrew/bin/brew; [[ -x $__brew ]] || __brew=/usr/local/bin/brew ;;
            linux*) __brew=/home/linuxbrew/.linuxbrew/bin/brew ;;
        esac
    fi
    [[ -x $__brew ]] && eval "$("$__brew" shellenv zsh)"
    unset __brew
fi
__path_prepend() {
    [[ -d $1 && ${path[(Ie)$1]} == 0 ]] && path=($1 $path)
}
if [[ $OSTYPE == darwin* ]]; then
    __path_prepend /Applications/Obsidian.app/Contents/MacOS
    __path_prepend "/Applications/Rex.app/Contents/Helpers/Rex Server.rex/Contents/MacOS"
fi
__path_prepend /usr/local/go/bin
export BUN_INSTALL="${BUN_INSTALL:-$HOME/.bun}"
for __bin in "$HOME/.lmstudio/bin" "$HOME/.opencode/bin" "$HOME/.cargo/bin" \
    "$HOME/.local/bin" "$HOME/.atuin/bin" "$HOME/.elan/bin" \
    "$BUN_INSTALL/bin" "$HOME/.pixi/bin"; do
    __path_prepend "$__bin"
done
unset __bin
unfunction __path_prepend

[[ -o interactive ]] || return 0
[[ -t 0 ]] && export GPG_TTY=$(tty)

# History and editing. Avoid Zsh's extended format in the shared history file.
export HISTFILE="$HOME/.histfile" HISTSIZE=25000 SAVEHIST=25000
setopt HIST_IGNORE_SPACE INTERACTIVE_COMMENTS
unsetopt EXTENDED_HISTORY
bindkey -v

# Native completion and optional Bash-only completions.
autoload -Uz compinit && compinit
zstyle ':completion:*' menu select
setopt AUTO_MENU
bindkey '^I' menu-complete
bindkey '^[[Z' reverse-menu-complete
if command -v pomo >/dev/null; then
    autoload -Uz bashcompinit && bashcompinit
    complete -C pomo pomo
fi

# Aliases and project shortcuts.
alias l='ls -lhaFS'
alias wl='watch -n 1 ls -lh'
alias v='nvim'
alias genv='printenv | grep -i'
alias countw='find . -type f | xargs wc -w | tail -1'
alias sb='source "$HOME/.zshrc"'
alias uvj='uv run --with jupyter jupyter lab'
alias uvip='uv run --with jupyter ipython'
[[ -d "$HOME/external_brain" ]] && alias cdo='cd "$HOME/external_brain"'
[[ -d "$HOME/workspace" ]] && alias cw='cd "$HOME/workspace"'
if [[ $OSTYPE == darwin* ]]; then
    alias nixu='darwin-rebuild switch --flake ~/nix-darwin#kovaxs'
    alias ssha='eval "$(ssh-agent -s)" && ssh-add'
    alias cdupct='cd "$HOME/Library/CloudStorage/OneDrive-UniversidadPolitécnicadeCartagena"'
    alias cdic='cd "$HOME/Library/Mobile Documents/com~apple~CloudDocs"'
    alias cdr='cd "$HOME/Library/CloudStorage"'
    alias cda='cd "$HOME/Library/CloudStorage/OneDrive-UniversidadPolitécnicadeCartagena/Escritorio/PAPILA_articles/RIF_clinical_paper/Elsevier_git"'
fi

# Label SSH sessions in tmux, restoring the window name afterwards.
__ssh_label() {
    [[ -n $TMUX_PANE ]] || return
    if [[ -n $1 ]]; then
        command tmux set-option -p -t "$TMUX_PANE" @ssh_host "$1" 2>/dev/null
    else
        command tmux set-option -pu -t "$TMUX_PANE" @ssh_host 2>/dev/null
    fi
    command tmux set-option -w -t "$TMUX_PANE" automatic-rename off \; set-option -w -t "$TMUX_PANE" automatic-rename on 2>/dev/null
}
ssh() {
    local host status
    host=$(command ssh -G "$@" 2>/dev/null | awk '$1 == "host" { print $2; exit }')
    [[ -n $host ]] && __ssh_label "$host"
    command ssh "$@"
    status=$?
    [[ -n $host ]] && __ssh_label
    return $status
}

# [Deprecated] Conda, on both macOS and Linux.
# if (( ! $+functions[conda] )); then
#     __conda=$(whence -p conda) || __conda=$HOME/miniconda3/bin/conda
#     if [[ -x $__conda ]] && __hook=$("$__conda" shell.zsh hook); then
#         eval "$__hook"
#     elif [[ -r $HOME/miniconda3/etc/profile.d/conda.sh ]]; then
#         . "$HOME/miniconda3/etc/profile.d/conda.sh"
#     fi
#     unset __conda __hook
# fi
# command -v conda >/dev/null && alias c='conda activate'
#
# Fuzzy finder and previews, with portable fallbacks.
export BAT_PAGER='less -R'
if command -v fzf >/dev/null; then
    for __fd in fd fdfind; do
        command -v "$__fd" >/dev/null || continue
        export FD_OPTIONS='--follow --exclude .git --exclude node_modules'
        export FZF_DEFAULT_COMMAND="$__fd --type f --type l $FD_OPTIONS"
        export FZF_CTRL_T_COMMAND="$__fd $FD_OPTIONS"
        export FZF_ALT_C_COMMAND="$__fd --type d $FD_OPTIONS"
        break
    done
    __preview='head -n 300 -- {}'
    __view='less -f -- {}'
    for __bat in bat batcat; do
        command -v "$__bat" >/dev/null || continue
        __preview="$__bat --style=numbers --color=always --line-range=:300 -- {}"
        __view="$__bat --style=numbers -- {}"
        break
    done
    export FZF_DEFAULT_OPTS="--no-mouse --height 50% --reverse --border --multi --inline-info"
    FZF_DEFAULT_OPTS+=" --preview='if file --mime -- {} | grep -q charset=binary; then echo Binary file; else $__preview; fi'"
    FZF_DEFAULT_OPTS+=" --preview-window='right:hidden:wrap'"
    FZF_DEFAULT_OPTS+=" --bind='f3:execute($__view),f2:toggle-preview,ctrl-d:half-page-down,ctrl-u:half-page-up,ctrl-a:select-all+accept'"
    __copy=''
    if [[ $OSTYPE == darwin* ]] && command -v pbcopy >/dev/null; then
        __copy=pbcopy
    elif [[ -n ${WAYLAND_DISPLAY:-} ]] && command -v wl-copy >/dev/null; then
        __copy=wl-copy
    elif [[ -n ${DISPLAY:-} ]] && command -v xclip >/dev/null; then
        __copy='xclip -selection clipboard'
    fi
    [[ -n $__copy ]] && FZF_DEFAULT_OPTS+=" --bind='ctrl-y:execute-silent(printf \"%s\\n\" {+} | $__copy)'"
    unset __fd __bat __preview __view __copy
    if [[ -z ${__fzf_bindings_loaded:-} ]]; then
        if __hook=$(fzf --zsh 2>/dev/null); then
            eval "$__hook"
        else
            for __script in /usr/share/doc/fzf/examples/key-bindings.zsh /usr/share/fzf/key-bindings.zsh; do
                [[ -r $__script ]] && . "$__script" && break
            done
            unset __script
        fi
        __fzf_bindings_loaded=1
        unset __hook
    fi
fi

# Match Bash's OS, Conda, user, directory, Git and status prompt.
[[ -r $HOME/dotfiles/.git-prompt.sh ]] && . "$HOME/dotfiles/.git-prompt.sh"
autoload -Uz add-zsh-hook
__ps1() {
    local exit_code=$? symbol git_part=''
    if [[ -n ${IN_NIX_SHELL:-} ]]; then
        symbol='%F{blue} '
    elif [[ $OSTYPE == darwin* ]]; then
        symbol='%F{white} '
    else
        symbol=' '
    fi
    (( $+functions[__git_ps1] )) && git_part=$(__git_ps1 '(%s )')
    PROMPT=$symbol
    if [[ -n ${CONDA_DEFAULT_ENV:-} ]]; then
        PROMPT+="%F{yellow}[%F{blue}${CONDA_DEFAULT_ENV//\%/%%}%F{yellow}] "
    fi
    PROMPT+="%F{green}%n%F{blue}  %1d%F{magenta} ${git_part//\%/%%}"
    if (( exit_code == 0 )); then PROMPT+='%F{green}✓'; else PROMPT+='%F{red}✗'; fi
    PROMPT+='%f '
}
add-zsh-hook precmd __ps1

# Initialize Atuin last so its bindings take precedence over fzf.
if command -v atuin >/dev/null && [[ -z ${__atuin_initialized:-} ]]; then
    eval "$(atuin init zsh)"
fi
# Do not initialize Worktrunk: wt is the unrelated bin_scripts command.
