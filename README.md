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

The installer first asks which distribution you use among ubuntu, arch, fedora, opensuse, or void, which terminal to set up (kitty or alacritty), and which extra shells you want (fish and/or zsh, given as a space- or comma-separated list, or all or none). Bash is installed regardless. On openSUSE, it detects Leap or Tumbleweed from `/etc/os-release` and adjusts the package-update aliases in the copied shell configuration files accordingly. Void Linux uses XBPS, installs the FiraCode Nerd Font and Noto CJK fonts, and enables nonfree and multilib repositories for Steam on x86_64 glibc systems. You then pick which chosen shell the selected terminal should use by default, a choice that does not touch the system login shell. Fastfetch configuration and image assets get copied for either terminal. The Kitty image renderer switches on only with Kitty; Alacritty keeps Fastfetch's default logo. Kitty's configuration is copied as well, and its shell is set even when Alacritty is the pick. FiraCode Nerd Font goes in for Kitty. After that, the installer asks whether to copy the Bash configuration plus the configurations for the extra shells you selected. Once copied, Bash and Zsh share a persistent history; Bash gains programmable completion, while Zsh leans on its built-in completion with suggestion and highlighting packages where available. Fish relies on its own built-in history and completion. Starship TOML files carry a separate prompt for Bash and, when selected, for Fish. The installer also copies terminal and desktop configuration files and calls sudo for system-wide wallpaper, NetworkManager, font, and package work.

## Scripts

The installer places executable `maintenance.sh` and `organizedlfolder.sh` scripts in `~/Scripts`. The installed maintenance script defaults to the distribution selected during setup; pass a distribution name when running the repository copy directly. Example: `~/Scripts/maintenance.sh [--yes] [--clean-cache] [--journal-days DAYS] [--health-check DEVICE]`. Package updates prompt for confirmation by default. Use `--yes` only when automatic confirmation is wanted, and `--clean-cache` to opt into package-cache cleanup. Journal retention defaults to 30 days and can be changed with `--journal-days DAYS`; use `0` to disable journal vacuuming. An optional, read-only SMART/NVMe report for a specified device is available with `--health-check DEVICE` (requires `smartctl`). The script skips manual TRIM when the systemd `fstrim.timer` is scheduled.

Run `~/Scripts/organizedlfolder.sh [--dry-run] [directory]` to organize top-level files in the target directory (default: `~/Downloads`). Text and Markdown files go directly into `Documents/`, PDFs into `Documents/PDF/`, and Office documents into `Documents/Office/`. Raster images, SVGs, and ICOs go into `Pictures/Photos/YYYY/MM/`, `Pictures/Vector/YYYY/MM/`, and `Pictures/Icons/YYYY/MM/` respectively; videos go into `Videos/YYYY/MM/`. These date folders use the date the organizer runs. Audio files go into `Music/` and compressed archives into `Archives/`. Dry-run reports intended moves without creating folders or moving files; conflicting destination names are reported and skipped. Run the installed test with `~/Scripts/organizedlfolder_test.sh`, or from the repository with `bash tests/organizedlfolder_test.sh`.

## Bash aliases

The distro-specific Bash configuration files share aliases and helper functions:

Navigation and listings: home, bd, .. through ..... , and cd.. give directory shortcuts through Zoxide's `cd` integration; changing directory lists its contents automatically. The ls and related aliases deliver hidden, detailed, sorted, and filtered listings. File operations and editors: cp and mv confirm before overwriting, rm sends files to trash, mkdir creates parent directories, and 000, 644, 666, 755, and 777 apply recursive permissions. vi, vim, and vis use Neovim, svi runs it with sudo, and top uses btop. Search and system information: grep uses ripgrep when available; h, p, f, ftext, and checkcommand help search history, processes, files, text, and command types. Further aliases report CPU-heavy processes, open ports, IP addresses, logs, mounted filesystems, disk usage, and file counts. Archives and utilities: mktar, mkbz2, mkgz, untar, unbz2, and ungz create or extract archives, and extract handles common archive formats. tree, treed, sha1, clickpaste, kssh, docker-clean, alert, rebootsafe, and rebootforce add further helpers. Git and system helpers: gcom stages and commits changes, while lazyg also pushes. hug and lanm restart their user services. cat uses bat or batcat depending on the detected distro family. Package management: Arch uses Pacman, openSUSE uses Zypper, Ubuntu uses APT, Fedora uses DNF, and Void Linux uses XBPS; upall (also available as update) updates packages and Flatpak. When `sysconfig.sh` copies the openSUSE configs, Leap uses `zypper up` for `upall`/`update`, while Tumbleweed uses `zypper dup`. Only the Arch Bash configuration defines yayf, a Yay-based package picker.

The Bash configuration also sets history and XDG environment defaults and initializes Zoxide and Starship when available. Check the selected bashrc_ file for its exact package commands.

## Fish aliases

Each distribution-specific Fish configuration comes with the following:

Navigation shortcuts include home, cd.., .. through ....., and bd to return to the previous directory; they use Zoxide's `cd` integration, as do the .3, .4, and .5 parent-directory shortcuts. Listing aliases ls, la, ll, and lt use lsd with grouped directories; cat calls bat, top calls btop, and df calls duf. File and editor helpers include cp, mv, rm, mkdir, vi, vim, and svi. The tree/treed and mktar, mkbz2, mkgz, untar, unbz2, and ungz aliases provide tree views and archive operations. Git aliases cover addall, addup, branch, checkout, commit, fetch, pull, push, tap, and newtag. Package management uses install, remove, cleanup, and upall (also available as update), which updates packages and Flatpak. Void Linux uses XBPS aliases in its new config; cleanup removes orphaned packages and outdated cached packages. When installed through `sysconfig.sh`, openSUSE Leap uses `zypper up` for `upall` and `distup`; Tumbleweed retains `zypper dup` for `upall` and `zypper dist-upgrade` for `distup`. Safe and useful commands include ping, ps, less, freshclam, grep, egrep, fgrep, cat, and df. Editors and terminal tools also include vis, em, emacs, jctl, ssn, sr, umatrix, nyan, and fortune. The Arch configuration also provides mirror, mirrors, mirrora, mirrord, and paccache for mirror and cache maintenance.

Fish launches Fastfetch for interactive greetings and starts Starship and Zoxide when they are installed. If bat is present, it also sets bat as the manual-page pager.

## ZSH Configuration

The distro-specific Zsh configuration files offer a shared set of aliases:

For navigation, home, cd.., .. through ....., and bd return to common directory locations through Zoxide's `cd` integration. Existing cdh and cdr shortcuts also change to the home directory and filesystem root. Listing aliases ls, la, ll, and lt use the same lsd options as Fish; lsa, lls, and lst remain synonyms for la, ll, and lt. File-operation aliases include cp, mv, rm, mkdir, ps, ping, less, multitail, and freshclam, with colored grep, egrep, and fgrep. Editor aliases vi and vim use Neovim, and svi runs it with sudo. tree/treed and the mktar, mkbz2, mkgz, untar, unbz2, and ungz aliases provide tree views and archive operations. Other utilities include cat (bat), top (btop), fortune, matrix, x, cls, and fpu. Package management uses install, remove, and upall (also available as update) with the distro's package manager; upall updates Flatpak on every distro. Void Linux uses XBPS in its new Zsh config. When installed through `sysconfig.sh`, openSUSE Leap uses `zypper up` and Tumbleweed uses `zypper dup`.

Zsh configurations also initialize Zoxide and Starship when available, launch Fastfetch at startup, turn on Emacs-style key bindings, and load whatever autosuggestions, syntax highlighting, and autocomplete plugins are available. 
