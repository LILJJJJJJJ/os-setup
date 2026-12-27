# os-setup

Personal shell, editor and terminal configs.

## Structure

```
.os-setup/
|-- .config/
|   |-- alacritty/     # terminal
|   |-- herdr/         # agent multiplexer
|   |-- karabiner/     # key remapping (macOS)
|   |-- nvim/          # editor
|   +-- yazi/          # file manager
|-- wallpapers/        # wallpaper for every system
|-- windows/           # everything for Windows 11
|   |-- setup.ps1      # setup script: start here
|   |-- apps.txt       # apps to install (winget)
|   |-- bloat.txt      # apps to remove
|   |-- preferences.ps1        # user preferences
|   |-- admin.ps1              # system settings and Firefox policies
|   |-- kanata.kbd             # key remaps, like Karabiner
|   +-- firefox-policies.json  # same policies as firefox.plist
|-- .gitignore         # keeps app-generated files out
|-- .zshrc             # shell config
|-- .zprofile          # Homebrew path (macOS)
|-- .macos             # system preferences (macOS)
|-- firefox.plist      # Firefox policies (macOS)
|-- Brewfile           # packages and apps (macOS)
|-- mac_setup.sh       # setup script (macOS)
+-- README.md
```

## Setup

### macOS

```sh
xcode-select --install    # provides git; wait for it to finish
git clone https://github.com/LILJJJJJJJ/os-setup.git ~/.os-setup
cd ~/.os-setup
./mac_setup.sh
```

#### Optional: set up pushing

```sh
git config --global user.name "Your Name"
git config --global user.email "you@example.com"

ssh-keygen -t ed25519 -C "you@example.com"
pbcopy < ~/.ssh/id_ed25519.pub   # add at GitHub → Settings → SSH and GPG keys

git -C ~/.os-setup remote set-url origin git@github.com:LILJJJJJJJ/os-setup.git
ssh -T git@github.com            # test the connection
```
Then install [Alacritty](https://github.com/alacritty/alacritty/releases), grant any permissions macOS asks for, and restart.

### Windows 11

In a normal (not admin) terminal:

```powershell
winget install --id Git.Git --exact --source winget
```

Open a new terminal so `git` is found, then:

```powershell
git clone https://github.com/LILJJJJJJJ/os-setup.git "$HOME\.os-setup"
cd "$HOME\.os-setup"
```

The script removes OneDrive. If you signed in to it, first open OneDrive settings → Sync and backup → Manage backup, turn off backup for every folder, and check that your files are back in the normal Desktop, Documents and Pictures folders.

Look through `windows\apps.txt` and `windows\bloat.txt`, then run:

```powershell
powershell -ExecutionPolicy Bypass -File .\windows\setup.ps1
```

Approve the admin prompts and restart.

To use the Copilot key as Right Ctrl, look for the Copilot key option under Settings → Bluetooth & devices → Keyboard, or Personalization → Text input. If Right Ctrl isn't offered, install the latest Windows updates.

[Kanata](https://github.com/jtroo/kanata) handles the other remaps and has a tray icon. Close it before playing games with strict anti-cheat.

Development happens in WSL. When you need it, run `wsl --install` in an admin terminal, restart, and follow the Linux steps below inside it.

### Linux

No setup script yet. Install `zsh`, `git`, `neovim`, `yazi`, `fzf`, `fastfetch` and any other tools you use, clone the repo to `~/.os-setup`, then link what you need:

```sh
mkdir -p ~/.config
ln -s ~/.os-setup/.zshrc ~/.zshrc
ln -s ~/.os-setup/.config/nvim ~/.config/nvim
```
