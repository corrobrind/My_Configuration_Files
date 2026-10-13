#!/bin/bash

# Copy dot files to proper location
cp -r ~/Projects/My_Configuration_Files/fastfetch ~/.config
cp -r ~/Projects/My_Configuration_Files/kitty ~/.config
sudo cp -r ~/Projects/My_Configuration_Files/Wallpapers/Anime /usr/share/wallpapers
sudo cp -r ~/Projects/My_Configuration_Files/Wallpapers/"Painted Landscapes" /usr/share/wallpapers
sudo cp -r ~/Projects/My_Configuration_Files/Wallpapers/"Video Games" /usr/share/wallpapers
sudo cp -r ~/Projects/My_Configuration_Files/"Account Avatars"/avatar.png /var/lib/AccountsService/icons/corey.png
cp ~/Projects/My_Configuration_Files/bashrc ~/.bashrc
cp ~/Projects/My_Configuration_Files/starship_bash.toml ~/.config
cp ~/Projects/My_Configuration_Files/starship_fish.toml ~/.config
cp ~/Projects/My_Configuration_Files/tmux.conf ~/.tmux.conf
cp ~/Projects/My_Configuration_Files/xonshrc ~/.xonshrc
cp ~/Projects/My_Configuration_Files/zshrc ~/.zshrc
cd ~/Projects/My_Configuration_Files/kglobalshortcutsrc ~/.config/kglobalshortcutsrc

#deploy bashrc and fish depending on distro
read -p "Enter your Linux distro (ubuntu/arch/cachyos/fedora): " DISTRO

if [[ "$DISTRO" == "ubuntu" ]]; then
    echo "Running Ubuntu specific commands"
    cp -r ~/Projects/My_Configuration_Files/config_ubuntu.fist ~/.config/fish/config.fish
    sudo apt update && sudo apt install fastfetch btop bat zoxide tealdeer asciiquarium nyancat
    tldr --update
elif [[ "$DISTRO" == "arch" ]]; then
    echo "Running Arch Linux specific commands"
    cp -r ~/Projects/My_Configuration_Files/config_arch.fish ~/.config/fish/config.fish
    sudo pacman -Syu
    sudo pacman -S fastfetch btop bat zoxide starship tealdeer asciiquarium nyancat
    tldr --update
elif [[ "$DISTRO" == "cachyos" ]]; then
    echo "Running Cachyos specific commands"
    cp -r ~/Projects/My_Configuration_Files/config_arch.fish ~/.config/fish/config.fish
    sudo pacman -Syu
    sudo pacman -S fastfetch btop bat zoxide starship tealdeer asciiquarium nyancat
    tldr --update
elif [[ "$DISTRO" == "fedora" ]]; then
    echo "Running Fedora specific commands"
    cp -r ~/Projects/My_Configuration_Files/config_fedora.fish ~/.config/fish/config.fish
    sudo cp -r ~/Projects/My_Configuration_Files/dnf.conf /etc/dnf/dnf.conf
    sudo dnf upgrade
    sudo dnf install fastfetch btop bat zoxide tealdeer asciiquarium nyancat
    tldr --update
  else
    echo "Unknown distribution"
fi

