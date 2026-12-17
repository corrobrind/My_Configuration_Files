# My Configuration Files

Personal configuration files for Bash, Fish, Zsh, Xonsh, Kitty, Starship,
Fastfetch, tmux, and desktop settings. The repository also includes wallpapers,
account avatars, and Linux distribution-specific package configurations.

## Installation

Clone the repository and run the installer from the repository directory:

```bash
git clone https://github.com/corrobrind/My_Configuration_Files.git
cd My_Configuration_Files
chmod +x install.sh
./install.sh
```

The installer asks which distro of `ubuntu`, `arch`, `fedora`, or `opensuse`, then
prompts before copying the Bash and Fish configurations and Starship TOML files.
It installs distribution-specific packages, copies the terminal and desktop
configuration files, and uses `sudo` for system-wide wallpaper, NetworkManager,
font, and package operations.

## Bash aliases

The distro-specific Bash configuration files provide:

- **Shell and navigation:** `c`, `cls`, `x`, `home`, `bd`, `..` through
  `.....`, `cd..`, and improved `ls` aliases with hidden files, sizes, sorting,
  and color.
- **Safe file operations:** `cp`, `mv`, `rm`, `mkdir`, and numeric `chmod`
  shortcuts such as `644`, `755`, and `777`.
- **Editor and system tools:** `vim`, `vi`, and `vis` use Neovim; `ebrc`
  edits `.bashrc`, `hlp` opens `.bashrc_help`, `checkcommand` checks command
  types, `svi` uses Neovim with sudo, and `freshclam` uses sudo.
- **Package management:** `install`, `update`, `upall`, and `remove` use the
  package manager for the selected distro. Arch also includes `yayf` and
  other Pacman-oriented helpers.
- **Archives and disk usage:** `tar` aliases for creating/extracting archives,
  `folders`, `folderssort`, `diskspace`, `mountedinfo`, and `countfiles`.
- **Process and network helpers:** `p`, `ps`, `topcpu`, `openports`,
  `ping`, `whatismyip`, `logs`, `kssh`, and `clickpaste`.
- **Utilities:** `alert`, `da`, `sha1`, `less`, `grep`, `cat`, `tree`,
  `treed`, `mx`, `rebootsafe`, `rebootforce`, `hug`, and `lanm`.

Review the appropriate `bashrc_<distro>` file before installation; some aliases
are distro-specific, especially package installation and removal commands.

## Fish aliases

The distro-specific Fish configuration files provide:

- **Navigation:** `cd` uses `z`, while `..`, `...`, `.3`, `.4`, and `.5`
  provide progressively higher parent-directory shortcuts.
- **Listing:** `ls`, `la`, `ll`, `lt`, and `l.` use `lsd`, with grouped
  directories, hidden files, long format, tree view, and human-readable sizes.
- **Git:** `addall`, `addup`, `branch`, `checkout`, `commit`, `fetch`,
  `pull`, `push`, `tap`, and `newtag`.
- **Package management:** `install`, `remove`, `cleanup`, and `upall` use the
  package manager for the selected distro. OpenSUSE additionally has `distup`,
  and Arch includes Pacman cache and mirror helpers.
- **Safe and useful commands:** `cp`, `mv`, `rm`, `mkdir`, `ping`, `ps`,
  `less`, `freshclam`, `grep`, `egrep`, `fgrep`, `cat`, and `df`.
- **Editors and terminal tools:** `vim`, `vis`, `svi`, `em`, `emacs`,
  `top`, `jctl`, `ssn`, `sr`, `umatrix`, `nyan`, and `fortune`.
- **Arch mirror maintenance:** Arch Fish configuration includes `mirror`,
  `mirrors`, `mirrora`, `mirrord`, and `paccache`.
