#!/bin/bash

# Copy dot files to proper location
cp -r /home/corey/Projects/My_Configuration_Files/fastfetch ~/.config
cp -r /home/corey/Projects/My_Configuration_Files/fish ~/.config
cp -r /home/corey/Projects/My_Configuration_Files/kitty ~/.config
cp -r /home/corey/Projects/My_Configuration_Files/Wallpapers ~/Pictures
mv /home/corey/Projects/My_Configuration_Files/bashrc /home/corey/Projects/My_Configuration_Files/.bashrc
cp /home/corey/Projects/My_Configuration_Files/.bashrc ~
cp /home/corey/Projects/My_Configuration_Files/starship.toml ~/.config
cp /home/corey/Projects/My_Configuration_Files/tmux.conf ~/.config
mv /home/corey/Projects/My_Configuration_Files/xonshrc /home/corey/Projects/My_Configuration_Files/.xonshrc
cp /home/corey/Projects/My_Configuration_Files/.xonshrc ~
mv /home/corey/Projects/My_Configuration_Files/zshrc /home/corey/Projects/My_Configuration_Files/.zshrc
cp /home/corey/Projects/My_Configuration_Files/.zshrc ~
