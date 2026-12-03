#
# ~/.bashrc
#

# If not running interactively, don't do anything
[[ $- != *i* ]] && return

alias '..'='cd ..'
alias ls='ls -Alh'
alias grep='grep --color=auto'
alias n='nvim'
alias c='clear'
alias cls='clear'
alias vs='run code-insiders'
alias vsc='run code-insiders'
alias agy='run antigravity'
alias lw='run librewolf'
alias hl='Hyprland'
alias wb='run waybar'
alias k='pkill'

run() {
    if [[ "$1" == "--verbose" ]]; then
        shift
        "$@"
    elif [[ "$2" == "--verbose" ]]; then
        local cmd="$1"
        shift 2
        "$cmd" "$@"
    else
        setsid -f "$@" >/dev/null 2>&1
    fi
}

PS1='[\u@\h \W]\$ '