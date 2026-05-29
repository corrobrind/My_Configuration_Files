# Lines configured by zsh-newuser-install
HISTFILE=~/.histfile
HISTSIZE=1000
SAVEHIST=1000
unsetopt beep
bindkey -e
# End of lines configured by zsh-newuser-install

#Zoxide
eval "$(zoxide init zsh)"
#Run on start
fastfetch

# Starship
eval "$(starship init zsh)"
# The following lines were added by compinstall
zstyle :compinstall filename '/home/corey/.zshrc'

autoload -Uz compinit
compinit
# End of lines added by compinstall

#Aliases
alias ls="lsd"
alias lls="lsd -lh"
alias lsa="lsd -alh"
alias lst="lsd --tree"
alias cat="bat"
alias top="glances"
alias svi="sudo nvim"
alias fortune="fortune-cm.fortune"
alias syu="sudo dnf update -y --refresh"
alias fpu="flatpak update"
alias ins="sudo dnf install"
alias rem="sudo dnf remove"
alias matrix="unimatrix -afs 95"
alias cdh="cd ~"
alias cdr="cd /"
alias x="exit"
alias c="clear"
#End
source /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh
source /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
source $HOME/zsh-autocomplete/zsh-autocomplete.plugin.zsh

