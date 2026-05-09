if status is-interactive
    # Commands to run in interactive sessions can go here
set -g fish_greeting ""
fastfetch

export MANPAGER="sh -c 'col -bx | bat -l man -p'"
export MANROFFOPT="-c"

    #Aliases
alias ls="lsd"
alias lls="lsd -lh"
alias lsa="lsd -alh"
alias lst="lsd --tree"
alias cat="bat"
alias top="btop"
alias vi="nvim"
alias svi="sudo nvim"
alias upd="sudo dnf update -y --refresh && flatpak update -y"
alias fpu="flatpak update"
alias ins="sudo dnf install"
alias rem="sudo dnf remove"
alias cdh="cd ~"
alias cdr="cd /"
alias x="exit"
alias c="clear"
alias date="date +%c"
alias fed="fresh"
alias sfed="sudo fresh"
end
starship init fish | source
zoxide init fish | source
