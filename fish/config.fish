if status is-interactive
    # Commands to run in interactive sessions can go here
fastfetch
unimatrix -afiws 99

    #Aliases
alias ls="lsd"
alias lls="lsd -lh"
alias lsa="lsd -alh"
alias lst="lsd --tree"
alias cat="bat"
alias top="glances"
alias svi="sudo nvim"
alias syu="sudo dnf update -y --refresh"
alias fpu="flatpak update"
alias ins="sudo dnf install"
alias rem="sudo dnf remove"
alias matrix="unimatrix -afs 95"
alias cdh="cd ~"
alias cdr="cd /"
alias x="exit"
alias c="clear"
end
starship init fish | source
