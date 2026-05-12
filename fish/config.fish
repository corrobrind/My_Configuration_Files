if status is-interactive
    # Commands to run in interactive sessions can go here
function fish_greeting
  if status is-interactive
    fastfetch --config $HOME/.config/fastfetch/config.jsonc
 end
end   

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
alias syu="sudo pacman -Syu"
alias fpu="flatpak update"
alias ins="sudo pacman -S"
alias rem="sudo pacman -Rs"
alias cd="z"
alias x="exit"
alias c="clear"
alias fed="fresh"
alias sfed="sudo fresh"
alias find="fd"
alias grep="rg"
alias weather="wttr 'greenwood, indiana'"
end
starship init fish | source
zoxide init fish | source
