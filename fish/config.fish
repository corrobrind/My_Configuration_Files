if status is-interactive
    # Commands to run in interactive sessions can go here
function fish_greeting
  if status is-interactive
    fastfetch --config $HOME/.config/fastfetch/config.jsonc
 end
end   

export MANPAGER="sh -c 'col -bx | bat -l man -p'"
export MANROFFOPT="-c"

### Aliases ###

# root priveleges
alias doas="doas --"

# navigation
alias cd='z'
alias ..='cd ..'
alias ...='cd ../..'
alias .3='cd ../../..'
alias .4='cd ../../../..'
alias .5='cd ../../../../..'
alias q='exit'
alias c='clear'

# vim and emacs
alias vim="nvim"
alias svi="sudo nvim"
alias em="/usr/bin/emacs -nw"
alias emacs="emacsclient -c -a 'emacs'"

# pacman and paru
alias install='sudo pacman -S'
alias remove='sudo pacman -Rs'
alias pacsyu='sudo pacman -Syyu'                 # update only standard pkgs
alias parusua="paru -Sua --noconfirm"            # update only AUR pkgs
alias parusyu="paru -Syu --noconfirm"            # update both standard pkgs and AUR pkgs
alias flatup='flatpak update'			 # update flatpaks
alias upall="paru -Syu --noconfirm && flatpak update"
alias unlock="sudo rm /var/lib/pacman/db.lck"    # remove pacman lock
alias cleanup='sudo pacman -Rns $(pacman -Qtdq)' # remove orphaned packages

# get fastest mirrrors
alias mirror="sudo reflector -f 30 -l 30 --number 10 --verbose --save /etc/pacman.d/mirrorlist"
alias mirrord="sudo reflector --latest 50 --number 20 --sort delay --save /etc/pacman.d/mirrorlist"
alias mirrors="sudo reflector --latest 50 --number 20 --sort score --save /etc/pacman.d/mirrorlist"
alias mirrora="sudo reflector --latest 50 --number 20 --sort age --save /etc/pacman.d/mirrorlist"

# changing ls to lsd
alias ls='lsd -lh --group-directories-first' # my preferred listing
alias la='lsd -a --group-directories-first' # all files and directories
alias ll='lsd -ls --group-directories-first' # long format
alias lt='lsd --tree --group-directories-first' # tree listing
alias l.='lsd -a | egrep "^/."'

# colorize grep output (good for log files)
alias grep='grep --color=auto'
alias egrep='egrep --color=auto'
alias fgrep='fgrep --color=auto'

# adding flags
alias cp="cp -i" # confirm before overwriting somethin
alias df='df -h' # human-readable sizes
alias free='free -m' #show sizes in MB

# change top to btop
alias top='btop'

# change cat to bat
alias cat="bat"

# change df to duf
alias df='duf'

# git
alias addup='git add -u'
alias addall='git add .'
alias branch='git branch'
alias checkout='git checkout'
alias commit='git commit -m'
alias fetch='git fetch'
alias pull='git pull origin'
alias push='git push origin'
alias tap='git tag'
alias newtag='git tag -a'

# shutdown and reboot
alias ssn="sudo shutdown now"
alias sr="sudo reboot"

# get error messages from Journalctl
alias jctl="journalctl -p 3 -xb"

# fun applications
alias cmatrix="cmatrix -au 2"
alias nyan="nyancat -ns"
alias fortune="fortune -o | cowsay | lolcat"

end
starship init fish | source
zoxide init fish | source
