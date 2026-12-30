# Zsh settings (macOS primary, with Linux fallback).
# Shared env and interactive settings live in ~/.config/shell/.

# Prefer native Homebrew and avoid duplicate Homebrew path entries.
if [[ $OSTYPE == darwin* && -x /opt/homebrew/bin/brew ]]; then
    [[ ${HOMEBREW_PREFIX:-} == /opt/homebrew ]] || eval "$(/opt/homebrew/bin/brew shellenv zsh)"
    for __bin in /Library/TeX/texbin /opt/homebrew/sbin /opt/homebrew/bin; do
        [[ -d $__bin ]] && path=($__bin ${path:#$__bin})
    done
    unset __bin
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

if [[ $OSTYPE == darwin* ]]; then
    for __bin in \
        /Applications/Obsidian.app/Contents/MacOS \
        "/Applications/Rex.app/Contents/Helpers/Rex Server.rex/Contents/MacOS"; do
        [[ -d $__bin && ${path[(Ie)$__bin]} == 0 ]] && path=($__bin $path)
    done
    unset __bin
fi

[[ -r $HOME/.config/shell/env.sh ]] && . "$HOME/.config/shell/env.sh"

[[ -o interactive ]] || return 0

[[ -r $HOME/.config/shell/interactive.sh ]] && . "$HOME/.config/shell/interactive.sh"

# History and editing. Avoid Zsh's extended format in the shared history file.
export SAVEHIST=25000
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

# Zsh & macOS aliases.
alias sb='source "$HOME/.zshrc"'
if [[ $OSTYPE == darwin* ]]; then
    alias ssha='eval "$(ssh-agent -s)" && ssh-add'
    alias cdupct='cd "$HOME/Library/CloudStorage/OneDrive-UniversidadPolitécnicadeCartagena"'
    alias cdic='cd "$HOME/Library/Mobile Documents/com~apple~CloudDocs"'
    alias cdr='cd "$HOME/Library/CloudStorage"'
    alias cda='cd "$HOME/Library/CloudStorage/OneDrive-UniversidadPolitécnicadeCartagena/Escritorio/PAPILA_articles/RIF_clinical_paper/Elsevier_git"'
fi

# Fzf clipboard and Zsh key bindings.
if command -v fzf >/dev/null; then
    __copy=''
    if [[ $OSTYPE == darwin* ]] && command -v pbcopy >/dev/null; then
        __copy=pbcopy
    elif [[ -n ${WAYLAND_DISPLAY:-} ]] && command -v wl-copy >/dev/null; then
        __copy=wl-copy
    elif [[ -n ${DISPLAY:-} ]] && command -v xclip >/dev/null; then
        __copy='xclip -selection clipboard'
    fi
    [[ -n $__copy ]] && FZF_DEFAULT_OPTS+=" --bind='ctrl-y:execute-silent(printf \"%s\\n\" {+} | $__copy)'"
    unset __copy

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

# Prompt: OS, Conda, user, directory, Git branch, exit status.
[[ -r $HOME/.config/shell/git-prompt.sh ]] && . "$HOME/.config/shell/git-prompt.sh"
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

# Add nix to path
if [[ -r /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh ]]; then
       source /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
   fi

# bun completions
[ -s "/Users/kovaxs/.bun/_bun" ] && source "/Users/kovaxs/.bun/_bun"
