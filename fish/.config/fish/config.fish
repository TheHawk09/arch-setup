# Disable greeting
set -g fish_greeting
fish_add_path ~/arch-setup/bin

# Auto-start Hyprland on TTY1 login
if status is-login
    if not set -q WAYLAND_DISPLAY; and test "$XDG_VTNR" = "1"
        exec start-hyprland
    end
end

# Clear screen + scrollback
alias c="printf '\033[2J\033[3J\033[H'"
alias cls="printf '\033[2J\033[3J\033[H'"
alias clear="printf '\033[2J\033[3J\033[H'"

# Tools
alias n='nvim'
alias cat='bat'
alias ls='eza --icons'
alias ll='eza --icons --git --time-style "+%Y-%m-%d %H:%M" -loAhb'
alias top='btop'
alias ff='fastfetch'
alias grep='rg'
alias find='fd'
alias lg='lazygit'

function y
    set tmp (mktemp -t "yazi-cwd.XXXXXX")
    yazi $argv --cwd-file="$tmp"
    if set cwd (command cat -- "$tmp"); and [ -n "$cwd" ]; and [ "$cwd" != "$PWD" ]
        builtin cd -- "$cwd"
    end
    rm -f -- "$tmp"
end

# Updates
alias u='sudo pacman -Syu'
alias ua='paru -Syu'

# Reload fish config
alias sf='source ~/.config/fish/config.fish'
alias nuke='rm -rf'
alias snuke='sudo rm -rf'

# Detached launcher
function run
    if test "$argv[1]" = "--verbose"
        $argv[2..]
    else if test "$argv[2]" = "--verbose"
        $argv[1] $argv[3..]
    else
        setsid -f $argv >/dev/null 2>&1
    end
end

# App aliases
alias vs='run code-insiders'
alias vsc='run code-insiders'
alias agy='run antigravity'
alias lw='run librewolf'
alias hl='Hyprland'
alias wb='run waybar'

# Kill aliases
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

# Zoxide & Starship
zoxide init fish | source
alias cd='z'
fzf --fish | source
set -gx STARSHIP_CONFIG ~/.cache/theme/starship.toml
starship init fish | source