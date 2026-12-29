# Bash settings for Linux. Login shells get here via ~/.bash_profile.
# Shared env and interactive settings live in ~/.config/shell/.

# Linux Homebrew, if installed.
if [[ -z ${HOMEBREW_PREFIX:-} ]]; then
    __brew=$(type -P brew) || __brew=/home/linuxbrew/.linuxbrew/bin/brew
    [[ -x $__brew ]] && eval "$("$__brew" shellenv bash)"
    unset __brew
fi

[[ -r $HOME/.config/shell/env.sh ]] && . "$HOME/.config/shell/env.sh"

# Everything below is for an interactive prompt, not scripts or remote commands.
[[ $- == *i* ]] || return 0

[[ -r $HOME/.config/shell/interactive.sh ]] && . "$HOME/.config/shell/interactive.sh"

# Bash history (HISTFILE and HISTSIZE are set in ~/.config/shell/interactive.sh).
export HISTFILESIZE=25000 HISTCONTROL=ignorespace
HISTTIMEFORMAT='%F %T '

# Keyboard & tab completion.
set -o vi
bind 'set show-all-if-ambiguous on'
bind 'TAB:menu-complete'
bind '"\e[Z": menu-complete-backward'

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

# Bash-specific aliases.
alias sb='source "$HOME/.bashrc"'

# Fzf Linux clipboard and Bash key bindings.
if command -v fzf >/dev/null; then
    __copy=''
    if [[ -n ${WAYLAND_DISPLAY:-} ]] && command -v wl-copy >/dev/null; then
        __copy=wl-copy
    elif [[ -n ${DISPLAY:-} ]] && command -v xclip >/dev/null; then
        __copy='xclip -selection clipboard'
    fi
    [[ -n $__copy ]] && FZF_DEFAULT_OPTS+=" --bind='ctrl-y:execute-silent(printf \"%s\\n\" {+} | $__copy)'"
    unset __copy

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

# Prompt: OS/Nix, Conda, user, directory, Git branch, exit status.
[[ -r $HOME/.config/shell/git-prompt.sh ]] && . "$HOME/.config/shell/git-prompt.sh"
__status_mark() {
    if [[ $? == 0 ]]; then printf '\001\033[32m\002✓'; else printf '\001\033[31m\002✗'; fi
}
if [[ -n ${IN_NIX_SHELL:-} ]]; then
    PS1='\[\e[34m\] '
else
    PS1=' '
fi
PS1+='${CONDA_DEFAULT_ENV:+\[\e[33m\][\[\e[34m\]${CONDA_DEFAULT_ENV}\[\e[33m\]]}'
PS1+=' \[\e[32m\]\u\[\e[34m\]  \W\[\e[35m\] '
declare -F __git_ps1 >/dev/null && PS1+='$(__git_ps1 "(%s )")'
PS1+='$(__status_mark) \[\e[0m\]'

# Initialize Atuin last so its bindings take precedence over fzf.
if command -v atuin >/dev/null && [[ -z ${__atuin_initialized:-} ]]; then
    eval "$(atuin init bash)"
fi
# Do not initialize Worktrunk: wt here is the unrelated bin_scripts command.
