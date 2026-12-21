export MANROFFOPT="-c"
set -x STARSHIP_CONFIG ~/.config/starship_fish.toml
### Aliases ###

# root priveleges
alias doas="doas --"

# Alias's to modified commands
alias cp='cp -i'
alias mv='mv -i'
alias rm='trash -v'
alias mkdir='mkdir -p'
alias ps='ps auxf'
alias ping='ping -c 10'
alias less='less -R'
alias multitail='multitail --no-repeat -c'
alias freshclam='sudo freshclam'

# navigation
alias home='cd ~'
alias cd..='cd ..'
alias ..='cd ..'
alias ...='cd ../..'
alias ....='cd ../../..'
alias .....='cd ../../../..'
alias .3='cd ../../..'
alias .4='cd ../../../..'
alias .5='cd ../../../../..'
alias bd='cd -'
alias x='exit'
alias cls='clear'

# vim and emacs
alias vim="nvim"
alias vi="nvim"
alias svi="sudo nvim"
alias vis='nvim "+set si"'
alias em="/usr/bin/emacs -nw"
alias emacs="emacsclient -c -a 'emacs'"

alias install='sudo xbps-install -S'
alias remove='sudo xbps-remove -R'
function upall
    sudo xbps-install -Su
    or return
    if command -q flatpak
        flatpak update
    end
end
alias update='upall'
alias cleanup='sudo xbps-remove -o && sudo xbps-remove -O' # remove orphaned packages and clean outdated cache

# changing ls to lsd
alias ls='lsd -lh --group-directories-first' # my preferred listing
alias la='lsd -a --group-directories-first' # all files and directories
alias ll='lsd -ls --group-directories-first' # long format
alias lt='lsd --tree --group-directories-first' # tree listing
alias tree='tree -CAhF --dirsfirst'
alias treed='tree -CAFd'
alias mktar='tar -cvf'
alias mkbz2='tar -cvjf'
alias mkgz='tar -cvzf'
alias untar='tar -xvf'
alias unbz2='tar -xvjf'
alias ungz='tar -xvzf'
alias l.='lsd -A | grep "^\\."'

# colorize grep output (good for log files)
alias grep='grep --color=auto'
alias egrep='egrep --color=auto'
alias fgrep='fgrep --color=auto'

# adding flags
alias cp="cp -i" # confirm before overwriting somethin
alias free='free -m' #show sizes in MB

# change top to btop
alias top='btop'

# change cat to bat
if command -q bat
    set -x MANPAGER "sh -c 'col -bx | bat -l man -p'"
    alias cat='bat'
else if command -q batcat
    set -x MANPAGER "sh -c 'col -bx | batcat -l man -p'"
    alias cat='batcat'
end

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

# sysconfig.sh appends the init-specific jctl implementation when installing this config.

# fun applications
alias umatrix="unimatrix --speed 90"
alias nyan="nyancat -ns"

if command -q starship
    starship init fish | source
end
if command -q zoxide
    zoxide init --cmd=cd fish | source
end
