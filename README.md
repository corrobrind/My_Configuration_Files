# My Configuration Files

This collection holds personal setup files for Bash, Fish, Zsh, Kitty, Starship, Fastfetch, tmux, along with desktop settings. On top of those, the repository carries wallpapers, account avatars, and package configurations tailored to each Linux distribution. 

## Screenshots

### Kitty terminal

| Bash | Fish |
| --- | --- |
| ![Kitty terminal running Bash](Screenshots/kitty-terminal-bash-shell.png) | ![Kitty terminal running Fish](Screenshots/kitty-terminal-fish-shell.png) |

## Installation

Clone the repository and run the installer from the repository directory:

```bash
git clone https://github.com/corrobrind/My_Configuration_Files.git
cd My_Configuration_Files
chmod +x sysconfig.sh
./sysconfig.sh
```

The installer first asks which distribution you use among ubuntu, arch, fedora, or opensuse, which terminal to set up (kitty or alacritty), and which extra shells you want (fish and/or zsh, given as a space- or comma-separated list, or all or none). Bash is installed regardless. You then pick which chosen shell the selected terminal should use by default, a choice that does not touch the system login shell. Fastfetch configuration and image assets get copied for either terminal. The Kitty image renderer switches on only with Kitty; Alacritty keeps Fastfetch's default logo. Kitty's configuration is copied as well, and its shell is set even when Alacritty is the pick. FiraCode Nerd Font goes in for Kitty. After that, the installer asks whether to copy the Bash configuration plus the configurations for the extra shells you selected. Once copied, Bash and Zsh share a persistent history; Bash gains programmable completion, while Zsh leans on its built-in completion with suggestion and highlighting packages where available. Fish relies on its own built-in history and completion. Starship TOML files carry a separate prompt for Bash and, when selected, for Fish. The installer also copies terminal and desktop configuration files and calls sudo for system-wide wallpaper, NetworkManager, font, and package work.

The installer places executable `maintenance.sh` and `organizedlfolder.sh` scripts in `~/Scripts`. The maintenance script is configured for the selected distribution; run it with `~/Scripts/maintenance.sh` to update packages and perform cleanup. Run `~/Scripts/organizedlfolder.sh [directory]` to sort PDFs and images into subfolders; it defaults to `~/Downloads`.

## Bash aliases

The distro-specific Bash configuration files share aliases and helper functions:

Navigation and listings: home, bd, .. through ..... , and cd.. give directory shortcuts through Zoxide's `cd` integration; changing directory lists its contents automatically. The ls and related aliases deliver hidden, detailed, sorted, and filtered listings. File operations and editors: cp and mv confirm before overwriting, rm sends files to trash, mkdir creates parent directories, and 000, 644, 666, 755, and 777 apply recursive permissions. vi, vim, and vis use Neovim, and svi runs it with sudo. Search and system information: grep uses ripgrep when available; h, p, f, ftext, and checkcommand help search history, processes, files, text, and command types. Further aliases report CPU-heavy processes, open ports, IP addresses, logs, mounted filesystems, disk usage, and file counts. Archives and utilities: mktar, mkbz2, mkgz, untar, unbz2, and ungz create or extract archives, and extract handles common archive formats. tree, treed, sha1, clickpaste, kssh, docker-clean, alert, rebootsafe, and rebootforce add further helpers. Git and system helpers: gcom stages and commits changes, while lazyg also pushes. hug and lanm restart their user services. cat uses bat or batcat depending on the detected distro family. Package management: Arch uses Pacman, openSUSE uses Zypper, and Ubuntu uses APT for the install, remove, update, and upall aliases, with upall also updating Flatpak. Fedora uses DNF. Only the Arch Bash configuration defines yayf, a Yay-based package picker.

The Bash configuration also sets history and XDG environment defaults and initializes Zoxide and Starship when available. Check the selected bashrc_ file for its exact package commands.

## Fish aliases

Each distribution-specific Fish configuration comes with the following:

Navigation shortcuts include home, cd.., .. through ....., and bd to return to the previous directory; they use Zoxide's `cd` integration, as do the .3, .4, and .5 parent-directory shortcuts. For listing and related tools, ls, la, ll, lt, and l call lsd to produce grouped-directory, hidden-file, long-format, and tree views, cat calls bat, top calls btop, and df calls duf. Git aliases cover addall, addup, branch, checkout, commit, fetch, pull, push, tap, and newtag. Package management uses install, remove, cleanup, and upall with Pacman on Arch, DNF on Fedora, Zypper on openSUSE, and APT on Ubuntu; Arch adds paccache and openSUSE adds distup. Safe and useful commands include cp, mv, rm, mkdir, ping, ps, less, freshclam, grep, egrep, fgrep, cat, and df. Editors and terminal tools include vim, vis, svi, em, emacs, top, jctl, ssn, sr, umatrix, nyan, and fortune. The Arch configuration also provides mirror, mirrors, mirrora, mirrord, and paccache for mirror and cache maintenance.

Fish launches Fastfetch for interactive greetings and starts Starship and Zoxide when they are installed. If bat is present, it also sets bat as the manual-page pager. Zsh aliases

## ZSH Configuration

The distro-specific Zsh configuration files offer a shared set of aliases:

For navigation, home, cd.., .. through ....., and bd return to common directory locations through Zoxide's `cd` integration. Existing cdh and cdr shortcuts also change to the home directory and filesystem root. For listing and terminal tools, ls (lsd), lls (lsd -lh), lsa (lsd -alh), lst (lsd: tree), cat (bat), and top (btop). Among editors and utilities, svi runs Neovim with sudo, fortune uses fortune-cm. fortune, matrix runs unimatrix -afs 95, x exits the shell, c clears it, and fpu updates Flatpak. Package management: every distro-specific Zsh configuration uses install, remove, and upall with its own package manager, Pacman on Arch, DNF on Fedora, Zypper on openSUSE, and APT on Ubuntu, and some upall aliases also update Flatpak.

Zsh configurations also initialize Zoxide and Starship when available, launch Fastfetch at startup, turn on Emacs-style key bindings, and load whatever autosuggestions, syntax highlighting, and autocomplete plugins are available. 
