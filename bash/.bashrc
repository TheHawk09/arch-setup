#
# ~/.bashrc
#

# If not running interactively, don't do anything
[[ $- != *i* ]] && return

alias '..'='cd ..'
alias ls='ls -Alh'
alias grep='grep --color=auto'
alias n='nvim'
alias c="printf '\033[2J\033[3J\033[H'"
alias cls="printf '\033[2J\033[3J\033[H'"
alias clear="printf '\033[2J\033[3J\033[H'"
alias vs='run code-insiders'
alias vsc='run code-insiders'
alias agy='run antigravity'
alias ag="run antigravity"
alias lw='run librewolf'
alias hl='Hyprland'
alias wb='run waybar'
alias k='pkill'
alias kwb='pkill waybar'
alias kvs='pkill code-insiders'
alias kvsc='pkill code-insiders'
alias kagy='pkill antigravity'
alias klw='pkill librewolf'
alias khl='pkill Hyprland'
alias kdc='pkill -9 vesktop'
alias win='pkill -x waybar; run quickshell'
alias linux='pkill -x quickshell; run waybar'
alias sb='source ~/.bashrc'
alias u='sudo pacman -Syu'
alias ua='paru -Syu'
alias ff='fastfetch'
alias nuke='rm -rf'
alias snuke='sudo rm -rf'
alias cat='bat'
alias ls='eza --icons'
alias ll='eza --icons --git --time-style "+%Y-%m-%d %H:%M" -loAhb'
alias top='btop'
alias grep='rg'
alias find='fd'
alias y='yazi'
alias lg='lazygit'
eval "$(zoxide init bash)"
alias cd='z'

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