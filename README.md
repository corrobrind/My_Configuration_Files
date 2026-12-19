# My Configuration Files

Personal configuration files for Bash, Fish, Zsh, Xonsh, Kitty, Starship,
Fastfetch, tmux, and desktop settings. The repository also includes wallpapers,
account avatars, and Linux distribution-specific package configurations.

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
chmod +x install.sh
./install.sh
```

The installer asks which distro of `ubuntu`, `arch`, `fedora`, or `opensuse`,
which terminal to install (`kitty` or `alacritty`), and which additional shells
to install (`fish`, `xonsh`, and/or `zsh`, as a space- or comma-separated list,
or `all`/`none`). Bash is always installed. Choose which selected shell the
chosen terminal should use by default; this does not change the system login
shell. Fastfetch configuration and image assets are copied for either terminal.
The Kitty image renderer is enabled only when Kitty is selected; Alacritty uses
Fastfetch's default logo. The Kitty configuration is also copied and its shell
is set even when Alacritty is selected. The installer installs FiraCode Nerd
Font for Kitty. It then asks whether to copy the Bash configuration and
configurations for the selected additional shells. When copied, Bash and Zsh
get persistent, shared history; Bash gets
programmable completion, and Zsh uses its built-in completion with
suggestion/highlighting packages where available. Fish and Xonsh use their
built-in history and completion. Xonsh configuration is available for all four
distros. Starship TOML files have a separate prompt for Bash and, when selected,
Fish. The installer also copies terminal and desktop configuration files and
uses `sudo` for system-wide wallpaper, NetworkManager, font, and package
operations.

## Bash aliases

The distro-specific Bash configuration files share aliases and helper functions:

- **Navigation and listings:** `home`, `bd`, `..` through `.....`, and `cd..`
  provide directory shortcuts. Changing directory automatically lists its
  contents. `ls` and related aliases provide hidden, detailed, sorted, and
  filtered listings.
- **File operations and editors:** `cp` and `mv` confirm before overwriting,
  `rm` uses `trash`, `mkdir` creates parent directories, and `000`, `644`,
  `666`, `755`, and `777` apply recursive permissions. `vi`, `vim`, and `vis`
  use Neovim; `svi` runs it with sudo.
- **Search and system information:** `grep` uses ripgrep when available;
  `h`, `p`, `f`, `ftext`, and `checkcommand` help search history, processes,
  files, text, and command types. Other aliases report CPU-heavy processes,
  open ports, IP addresses, logs, mounted filesystems, disk usage, and file
  counts.
- **Archives and utilities:** `mktar`, `mkbz2`, `mkgz`, `untar`, `unbz2`, and
  `ungz` create or extract archives; `extract` handles common archive formats.
  `tree`, `treed`, `sha1`, `clickpaste`, `kssh`, `docker-clean`, `alert`,
  `rebootsafe`, and `rebootforce` provide additional helpers.
- **Git and system helpers:** `gcom` stages and commits changes; `lazyg` also
  pushes. `hug` and `lanm` restart their user services. `cat` uses `bat` or
  `batcat` depending on detected distro family.
- **Package management:** Arch uses Pacman, openSUSE uses Zypper, and Ubuntu
  uses APT for the `install`, `remove`, `update`, and `upall` aliases; `upall`
  also updates Flatpak. Fedora uses DNF. Only the Arch Bash configuration
  defines `yayf`, a Yay-based package picker.

The Bash configuration also sets history and XDG environment defaults, and
initializes Zoxide and Starship when available. Check the selected
`bashrc_<distro>` file for its exact package commands.

## Fish aliases

All distro-specific Fish configurations provide:

- **Navigation:** `cd` uses `z`, while `..`, `...`, `.3`, `.4`, and `.5`
  provide progressively higher parent-directory shortcuts.
- **Listing and tools:** `ls`, `la`, `ll`, `lt`, and `l.` use `lsd` for
  grouped-directory, hidden-file, long-format, and tree listings. `cat` uses
  `bat`, `top` uses `btop`, and `df` uses `duf`.
- **Git:** `addall`, `addup`, `branch`, `checkout`, `commit`, `fetch`,
  `pull`, `push`, `tap`, and `newtag`.
- **Package management:** `install`, `remove`, `cleanup`, and `upall` use
  Pacman on Arch, DNF on Fedora, Zypper on openSUSE, and APT on Ubuntu.
  Arch additionally has `paccache`; openSUSE has `distup`.
- **Safe and useful commands:** `cp`, `mv`, `rm`, `mkdir`, `ping`, `ps`,
  `less`, `freshclam`, `grep`, `egrep`, `fgrep`, `cat`, and `df`.
- **Editors and terminal tools:** `vim`, `vis`, `svi`, `em`, `emacs`,
  `top`, `jctl`, `ssn`, `sr`, `umatrix`, `nyan`, and `fortune`.
- **Arch mirror helpers:** The Arch configuration provides `mirror`,
  `mirrors`, `mirrora`, `mirrord`, and `paccache` for mirror and cache
  maintenance.

Fish runs Fastfetch for interactive greetings and initializes Starship and
Zoxide when installed. If `bat` is available, it also configures it as the
manual-page pager.

## Zsh aliases

The distro-specific Zsh configuration files provide a shared set of aliases:

- **Listing and terminal tools:** `ls` (`lsd`), `lls` (`lsd -lh`), `lsa`
  (`lsd -alh`), `lst` (`lsd --tree`), `cat` (`bat`), and `top` (`btop`).
- **Editors and utilities:** `svi` runs Neovim with sudo,
  `fortune` uses `fortune-cm.fortune`, `matrix` runs `unimatrix -afs 95`,
  `cdh` changes to the home directory, `cdr` changes to `/`, `x` exits the
  shell, `c` clears it, and `fpu` updates Flatpak.
- **Package management:** All distro-specific Zsh configurations use `install`,
  `remove`, and `upall` for their distro's package manager: Pacman on Arch, DNF
  on Fedora, Zypper on openSUSE, and APT on Ubuntu. Some `upall` aliases also
  update Flatpak.

Zsh configurations also initialize Zoxide and Starship when available, run
Fastfetch at startup, enable Emacs-style key bindings, and load available
autosuggestions, syntax highlighting, and autocomplete plugins.

## Xonsh aliases

The distro-specific Xonsh configurations share these aliases:

- **Listing and terminal tools:** `ls` (`lsd`), `lls` (`lsd -lh`), `lsa`
  (`lsd -alh`), `lst` (`lsd --tree`), `cat` (`bat`), and `top` (`btop`).
- **Editors and utilities:** `svi` runs Neovim with sudo,
  `fortune` uses `fortune-cm.fortune`, `matrix` runs `unimatrix -afs 95`,
  `cdh` changes to the home directory, `cdr` changes to `/`, `x` exits the
  shell, `c` clears it, and `fpu` updates Flatpak.
- **Package management:** All distro-specific Xonsh configurations use
  `install`, `remove`, and `upall` for the distro's package manager: Pacman on
  Arch, DNF on Fedora, Zypper on openSUSE, and APT on Ubuntu. `upall` also
  updates Flatpak where configured.

The Xonsh configurations use the `fruity` color style, load the `coreutils` and
`prompt_starship` Xontribs, and initialize Zoxide when available. Fastfetch
runs at startup when installed.
