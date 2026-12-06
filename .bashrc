# Bash settings for macOS and Linux. Login shells get here via ~/.bash_profile.
# Find a section: grep -n '^# ---' ~/.bashrc
# Reload with `sb`; start a fresh shell to test startup hooks or removed aliases.

# --- Environment & command lookup (all shells) ---
# EDITOR is the default for programs that ask Bash which editor to launch.
export EDITOR=nvim
if [[ $OSTYPE == darwin* ]]; then
    export BASH_SILENCE_DEPRECATION_WARNING=1
fi

# Select native Brew even if a parent shell inherited the Intel/Nix launcher.
if [[ $OSTYPE == darwin* && -x /opt/homebrew/bin/brew ]]; then
    if [[ ${HOMEBREW_PREFIX:-} != /opt/homebrew ]]; then
        eval "$(/opt/homebrew/bin/brew shellenv bash)"
    fi
    # path_helper and nix-darwin can already include these entries further down.
    # Move them to the front without accumulating copies when .bashrc is reloaded.
    __paths=":${PATH}:"
    for __bin in /Library/TeX/texbin /opt/homebrew/sbin /opt/homebrew/bin; do
        [[ -d $__bin ]] || continue
        while [[ $__paths == *:"$__bin":* ]]; do
            __paths=${__paths/:"$__bin":/:}
        done
        __paths=":$__bin$__paths"
    done
    PATH=${__paths#:}; export PATH=${PATH%:}
    unset __paths __bin
elif [[ -z ${HOMEBREW_PREFIX:-} ]]; then
    if ! __brew=$(type -P brew); then
        case $OSTYPE in
        darwin*)
            __brew=/opt/homebrew/bin/brew
            [[ -x $__brew ]] || __brew=/usr/local/bin/brew
            ;;
        linux*) __brew=/home/linuxbrew/.linuxbrew/bin/brew ;;
        esac
    fi
    [[ -x $__brew ]] && eval "$("$__brew" shellenv bash)"
    unset __brew
fi

__path_prepend() {
    if [[ -d $1 && :$PATH: != *:"$1":* ]]; then
        export PATH="$1${PATH:+:$PATH}"
    fi
}
if [[ $OSTYPE == darwin* ]]; then
    __path_prepend /Applications/Obsidian.app/Contents/MacOS
    __path_prepend "/Applications/Rex.app/Contents/Helpers/Rex Server.rex/Contents/MacOS"
fi
__path_prepend /usr/local/go/bin
export BUN_INSTALL="${BUN_INSTALL:-$HOME/.bun}"
# Add a tool's bin directory here to make its commands available. Missing paths
# are skipped; among newly added directories, the last entry gets first priority.
for __bin in "$HOME/.lmstudio/bin" "$HOME/.opencode/bin" "$HOME/.cargo/bin" \
    "$HOME/.local/bin" "$HOME/.atuin/bin" "$HOME/.elan/bin" \
    "$BUN_INSTALL/bin" "$HOME/.pixi/bin"; do
    __path_prepend "$__bin"
done
unset __bin
unset -f __path_prepend

# Everything below is for a person at a prompt, not scripts or remote commands.
[[ $- == *i* ]] || return 0

# Let GPG request a passphrase on this terminal.
if [[ -t 0 ]]; then
    GPG_TTY=$(tty)
    export GPG_TTY
fi

# --- Bash history ---
# HISTSIZE limits commands in memory; HISTFILESIZE limits lines on disk.
# ignorespace keeps commands beginning with a space out of Bash history.
# Atuin's separate history/search hook is at the end of this file.
export HISTFILE="$HOME/.histfile"
export HISTSIZE=25000 HISTFILESIZE=25000 HISTCONTROL=ignorespace
HISTTIMEFORMAT='%F %T '

# --- Keyboard & tab completion ---
# Change vi to emacs for Emacs editing keys. Tab and Shift-Tab cycle matches.
set -o vi
bind 'set show-all-if-ambiguous on'
bind 'TAB:menu-complete'
bind '"\e[Z": menu-complete-backward'

# Completion: prefer Homebrew's installation, then the distro copy.
if [[ -z ${BASH_COMPLETION_VERSINFO:-} ]]; then
    if [[ -n ${HOMEBREW_PREFIX:-} && -r $HOMEBREW_PREFIX/etc/profile.d/bash_completion.sh ]]; then
        . "$HOMEBREW_PREFIX/etc/profile.d/bash_completion.sh"
    elif [[ -r /usr/share/bash-completion/bash_completion ]]; then
        . /usr/share/bash-completion/bash_completion
    fi
fi
if [[ -n ${HOMEBREW_PREFIX:-} && -r $HOMEBREW_PREFIX/etc/bash_completion.d/pass ]]; then
    . "$HOMEBREW_PREFIX/etc/bash_completion.d/pass"
fi
command -v pomo >/dev/null && complete -C pomo pomo

# --- Aliases & directory shortcuts ---
# Everyday commands
alias l='ls -lhaFS'
alias wl='watch -n 1 ls -lh'
alias v='nvim'
alias genv='printenv | grep -i'
alias countw='find . -type f | xargs wc -w | tail -1'
alias sb='source "$HOME/.bashrc"'

# Containers and Python tools (the Conda activation alias lives with its hook)
# alias kubeclt='minikube kubectl --'
# alias ctop='TERM="${TERM/#tmux/screen}" ctop'
alias uvj='uv run --with jupyter jupyter lab'
alias uvip='uv run --with jupyter ipython'

# Project directories are shared; cloud-storage paths below are macOS-specific.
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

# --- SSH window labels in tmux ---
# This wrapper records the host in @ssh_host. To change how the label looks,
# edit automatic-rename-format in .tmux.conf; use `command ssh` to skip labeling.
# A plain function (not a subshell) so ssh stays the pane's foreground command.
__ssh_label() {
    [[ -n "$TMUX_PANE" ]] || return
    # changing a user option doesn't refresh the window name; toggling automatic-rename does
    if [[ -n "$1" ]]; then
        command tmux set-option -p -t "$TMUX_PANE" @ssh_host "$1" 2>/dev/null
    else
        command tmux set-option -pu -t "$TMUX_PANE" @ssh_host 2>/dev/null
    fi
    command tmux set-option -w -t "$TMUX_PANE" automatic-rename off \; set-option -w -t "$TMUX_PANE" automatic-rename on 2>/dev/null
}
ssh() {
    local host status
    host=$(command ssh -G "$@" 2>/dev/null | awk '$1 == "host" { print $2; exit }')
    [[ -n "$host" ]] && __ssh_label "$host"
    command ssh "$@"
    status=$?
    [[ -n "$host" ]] && __ssh_label
    return $status
}

# --- Conda activation ---
# Use conda from PATH first. For a custom install outside PATH, change the
# miniconda3 paths here. The prompt section controls the environment label.
if ! declare -F conda >/dev/null; then
    __conda=$(type -P conda) || __conda=$HOME/miniconda3/bin/conda
    if [[ -x $__conda ]] && __hook=$("$__conda" shell.bash hook); then
        eval "$__hook"
    elif [[ -r $HOME/miniconda3/etc/profile.d/conda.sh ]]; then
        . "$HOME/miniconda3/etc/profile.d/conda.sh"
    fi
    unset __conda __hook
fi
command -v conda >/dev/null && alias c='conda activate'

# --- Fuzzy finder (fzf) & file previews ---
export BAT_PAGER='less -R'
if command -v fzf >/dev/null; then
    # Search scope: edit FD_OPTIONS to follow links or exclude directories.
    # Ctrl-T picks paths; Alt-C picks a directory to enter.
    for __fd in fd fdfind; do
        command -v "$__fd" >/dev/null || continue
        export FD_OPTIONS='--follow --exclude .git --exclude node_modules'
        export FZF_DEFAULT_COMMAND="$__fd --type f --type l $FD_OPTIONS"
        export FZF_CTRL_T_COMMAND="$__fd $FD_OPTIONS"
        export FZF_ALT_C_COMMAND="$__fd --type d $FD_OPTIONS"
        break
    done

    # Preview content and F3 viewer: prefer bat, with head/less as fallbacks.
    __preview='head -n 300 -- {}'
    __view='less -f -- {}'
    for __bat in bat batcat; do
        command -v "$__bat" >/dev/null || continue
        __preview="$__bat --style=numbers --color=always --line-range=:300 -- {}"
        __view="$__bat --style=numbers -- {}"
        break
    done

    # Picker layout, preview placement, and keys active inside the picker.
    export FZF_DEFAULT_OPTS="--no-mouse --height 50% --reverse --border --multi --inline-info"
    FZF_DEFAULT_OPTS+=" --preview='if file --mime -- {} | grep -q charset=binary; then echo Binary file; else $__preview; fi'"
    FZF_DEFAULT_OPTS+=" --preview-window='right:hidden:wrap'"
    FZF_DEFAULT_OPTS+=" --bind='f3:execute($__view),f2:toggle-preview,ctrl-d:half-page-down,ctrl-u:half-page-up,ctrl-a:select-all+accept'"

    # Ctrl-Y copies selected paths if this session has a clipboard backend.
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

    # Older distro packages ship the bindings as files instead of `fzf --bash`.
    if [[ -z ${__fzf_bindings_loaded:-} ]]; then
        if __hook=$(fzf --bash 2>/dev/null); then
            eval "$__hook"
        else
            for __script in /usr/share/doc/fzf/examples/key-bindings.bash /usr/share/bash-completion/completions/fzf; do
                [[ -r $__script ]] && . "$__script"
            done
            unset __script
        fi
        __fzf_bindings_loaded=1
        unset __hook
    fi
fi

# --- Prompt: OS, Conda environment, user, directory, Git branch, exit status ---
# Build PS1 directly so PROMPT_COMMAND stays available for history hooks.
if [[ -r $HOME/dotfiles/.git-prompt.sh ]]; then
    . "$HOME/dotfiles/.git-prompt.sh"
fi
__status_mark() {
    # Readline's nonprinting delimiters keep the colored mark one column wide.
    if [[ $? == 0 ]]; then printf '\001\033[32m\002✓'; else printf '\001\033[31m\002✗'; fi
}
if [[ -n ${IN_NIX_SHELL:-} ]]; then
    PS1='\[\e[34m\] '
elif [[ $OSTYPE == darwin* ]]; then
    PS1='\[\e[37m\] '
else
    PS1=' '
fi
# Reorder or remove the PS1 segments below to change what appears. Keep color
# escapes inside \[ and \] so Bash can wrap long command lines correctly.
PS1+='${CONDA_DEFAULT_ENV:+\[\e[33m\][\[\e[34m\]${CONDA_DEFAULT_ENV}\[\e[33m\]]}' # active Conda env
PS1+=' \[\e[32m\]\u\[\e[34m\]  \W\[\e[35m\] '                                    # user and current directory
declare -F __git_ps1 >/dev/null && PS1+='$(__git_ps1 "(%s )")'
PS1+='$(__status_mark) \[\e[0m\]'

# --- Atuin history search ---
# Keep this after fzf so Atuin gets the final say on shared keys such as Ctrl-R.
if command -v atuin >/dev/null && [[ -z ${__atuin_initialized:-} ]]; then
    eval "$(atuin init bash)"
fi
# Do not initialize Worktrunk: wt here is the unrelated bin_scripts command.
