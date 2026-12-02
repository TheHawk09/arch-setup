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
alias vs='code-insiders'
alias vsc='code-insiders'
alias agy='antigravity'
alias lw='librewolf'

PS1='[\u@\h \W]\$ '