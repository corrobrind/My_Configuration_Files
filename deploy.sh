#!/bin/bash

# Copy dot files to proper location
cp -r /home/corey/Projects/My_Configuration_Files/fastfetch ~/.config
cp -r /home/corey/Projects/My_Configuration_Files/fish ~/.config
cp -r /home/corey/Projects/My_Configuration_Files/kitty ~/.config
sudo cp -r ~/Projects/My_Configuration_Files/Wallpapers/Anime /usr/share/wallpapers
sudo cp -r ~/Projects/My_Configuration_Files/Wallpapers/"Painted Landscapes" /usr/share/wallpapers
sudo cp -r ~/Projects/My_Configuration_Files/Wallpapers/"Video Games" /usr/share/wallpapers
sudo cp -r ~/Projects/My_Configuration_Files/"Account Avatars"/avatar.png /var/lib/AccountsService/icons/corey.png
cp /home/corey/Projects/My_Configuration_Files/bashrc ~/.bashrc
cp /home/corey/Projects/My_Configuration_Files/starship.toml ~/.config
cp /home/corey/Projects/My_Configuration_Files/tmux.conf ~/.tmux.conf
cp /home/corey/Projects/My_Configuration_Files/xonshrc ~/.xonshrc
cp /home/corey/Projects/My_Configuration_Files/zshrc ~/.zshrc
