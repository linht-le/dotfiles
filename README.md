# dotfiles

Automated dev environment setup for new machines (desktop or VPS).

## Usage

```bash
git clone git@github.com:<your-username>/dotfiles.git
cd dotfiles
./setup.sh
```

## What it sets up

All steps are interactive (asks Y/n before installing):

| Step | Tool |
|------|------|
| 1 | System packages: git, curl, wget, unzip, build-essential, htop |
| 2 | Tilix terminal (set as default) |
| 3 | ibus-bamboo (Vietnamese input) |
| 4 | Zsh + Oh My Zsh (theme: `bureau`, plugins: autosuggestions, syntax-highlighting) |
| 5 | Nano config (keybindings, colors, syntax highlighting) |
| 6 | SSH keys + Git account auto-switch |
| 7 | Docker + Docker Compose |
| 8 | nvm, uv, Miniconda |

## Structure

```
.
├── setup.sh                      # Main setup script
├── configs/
│   ├── .zshrc                    # Zsh config
│   └── .nanorc                   # Nano config
├── bin/
│   └── set-git-account.sh       # Auto git account switch per repo
└── README.md
```
