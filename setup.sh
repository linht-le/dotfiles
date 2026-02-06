#!/bin/bash
set -e

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

DOTFILES_DIR="$(cd "$(dirname "$0")" && pwd)"

info()    { echo -e "${GREEN}[OK]${NC}    $1"; }
warn()    { echo -e "${YELLOW}[WARN]${NC}  $1"; }
error()   { echo -e "${RED}[ERROR]${NC} $1"; }
section() { echo -e "\n${BLUE}=== $1 ===${NC}"; }

ask() {
    read -p "$1 [Y/n]: " answer
    [[ -z "$answer" || "$answer" =~ ^[Yy]$ ]]
}

# -----------------------------------------------------------
section "1/9 - System packages"
# -----------------------------------------------------------
PACKAGES=(git curl wget unzip build-essential htop)

sudo apt-get update -qq
for pkg in "${PACKAGES[@]}"; do
    if dpkg -s "$pkg" &>/dev/null; then
        info "$pkg already installed"
    else
        sudo apt-get install -y -qq "$pkg"
        info "$pkg installed"
    fi
done

# -----------------------------------------------------------
section "2/9 - Tilix terminal"
# -----------------------------------------------------------
if dpkg -s tilix &>/dev/null; then
    info "Tilix already installed"
else
    if ask "Install Tilix terminal?"; then
        sudo apt-get install -y -qq tilix
        sudo update-alternatives --set x-terminal-emulator /usr/bin/tilix.wrapper
        info "Tilix installed and set as default terminal"
    fi
fi

# -----------------------------------------------------------
section "3/9 - ibus-bamboo (Vietnamese input)"
# -----------------------------------------------------------
if dpkg -s ibus-bamboo &>/dev/null; then
    info "ibus-bamboo already installed"
else
    if ask "Install ibus-bamboo (Vietnamese input)?"; then
        sudo add-apt-repository -y ppa:bamboo-engine/ibus-bamboo
        sudo apt-get update -qq
        sudo apt-get install -y -qq ibus-bamboo
        ibus restart 2>/dev/null || true
        info "ibus-bamboo installed. Go to Settings -> Keyboard -> Input Sources to add Vietnamese (Bamboo)"
    fi
fi

# -----------------------------------------------------------
section "4/9 - Zsh + Oh My Zsh"
# -----------------------------------------------------------
if ask "Install Zsh + Oh My Zsh?"; then
    if ! command -v zsh &>/dev/null; then
        sudo apt-get install -y -qq zsh
        info "zsh installed"
    else
        info "zsh already installed"
    fi

    CURRENT_SHELL="$(basename "$SHELL")"
    if [ "$CURRENT_SHELL" != "zsh" ]; then
        sudo chsh -s "$(which zsh)" "$USER"
        info "Default shell changed to zsh"
    else
        info "zsh is already default shell"
    fi

    if [ ! -d "$HOME/.oh-my-zsh" ]; then
        sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended
        info "Oh My Zsh installed"
    else
        info "Oh My Zsh already installed"
    fi

    # Plugins
    ZSH_CUSTOM="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"

    declare -A PLUGINS=(
        ["zsh-autosuggestions"]="https://github.com/zsh-users/zsh-autosuggestions.git"
        ["zsh-syntax-highlighting"]="https://github.com/zsh-users/zsh-syntax-highlighting.git"
    )

    for plugin in "${!PLUGINS[@]}"; do
        PLUGIN_DIR="$ZSH_CUSTOM/plugins/$plugin"
        if [ ! -d "$PLUGIN_DIR" ]; then
            git clone --quiet "${PLUGINS[$plugin]}" "$PLUGIN_DIR"
            info "Plugin installed: $plugin"
        else
            info "Plugin exists: $plugin"
        fi
    done

    # Copy .zshrc
    if [ -f "$HOME/.zshrc" ]; then
        cp "$HOME/.zshrc" "$HOME/.zshrc.backup"
        warn "Backed up existing .zshrc -> .zshrc.backup"
    fi
    cp "$DOTFILES_DIR/configs/.zshrc" "$HOME/.zshrc"
    info "Copied .zshrc"
fi

# -----------------------------------------------------------
section "5/9 - Nano config"
# -----------------------------------------------------------
if [ -f "$HOME/.nanorc" ]; then
    cp "$HOME/.nanorc" "$HOME/.nanorc.backup"
    warn "Backed up existing .nanorc -> .nanorc.backup"
fi
cp "$DOTFILES_DIR/configs/.nanorc" "$HOME/.nanorc"
info "Copied .nanorc"

# -----------------------------------------------------------
section "6/9 - SSH + Git accounts"
# -----------------------------------------------------------
if ask "Setup SSH + Git accounts?"; then

if ! dpkg -s openssh-client &>/dev/null; then
    sudo apt-get install -y -qq openssh-client
    info "openssh-client installed"
else
    info "openssh-client already installed"
fi

mkdir -p "$HOME/.ssh"
chmod 700 "$HOME/.ssh"
mkdir -p "$HOME/bin"

ACCOUNTS_BLOCK=""
SSH_CONFIG_BLOCK=""
while true; do
    echo ""
    read -p "Add a GitHub account? [Y/n]: " ADD_ACCOUNT
    [[ "$ADD_ACCOUNT" =~ ^[Nn]$ ]] && break

    read -p "  SSH Host alias (e.g. git-personal): " SSH_HOST
    read -p "  Git username: " GIT_USER
    read -p "  Git email: " GIT_EMAIL

    if [[ -z "$SSH_HOST" || -z "$GIT_USER" || -z "$GIT_EMAIL" ]]; then
        warn "Skipped: missing fields"
        continue
    fi

    KEY_FILE="$HOME/.ssh/id_ed25519_${SSH_HOST}"
    if [ ! -f "$KEY_FILE" ]; then
        ssh-keygen -t ed25519 -C "$GIT_EMAIL" -f "$KEY_FILE" -N ""
        info "SSH key generated: $KEY_FILE"
    else
        info "SSH key already exists: $KEY_FILE"
    fi

    ACCOUNTS_BLOCK+="  \"$SSH_HOST\" \"$GIT_USER|$GIT_EMAIL\"\n"
    SSH_CONFIG_BLOCK+="Host $SSH_HOST\n  HostName github.com\n  User git\n  IdentityFile $KEY_FILE\n  IdentitiesOnly yes\n\n"
    info "Added: $GIT_USER <$GIT_EMAIL> ($SSH_HOST)"

    echo ""
    info "Public key for $SSH_HOST (add this to GitHub):"
    cat "${KEY_FILE}.pub"
    echo ""
done

# Write SSH config
if [[ -n "$SSH_CONFIG_BLOCK" ]]; then
    if [ -f "$HOME/.ssh/config" ]; then
        cp "$HOME/.ssh/config" "$HOME/.ssh/config.backup"
        warn "Backed up existing SSH config -> ~/.ssh/config.backup"
    fi
    echo -e "$SSH_CONFIG_BLOCK" > "$HOME/.ssh/config"

    # Append global defaults
    cat >> "$HOME/.ssh/config" << 'SSHDEFAULT'
Host *
    HostKeyAlgorithms=+ssh-rsa
    PubkeyAcceptedAlgorithms=+ssh-rsa
SSHDEFAULT
    chmod 600 "$HOME/.ssh/config"
    info "Generated ~/.ssh/config"
fi

# Generate set-git-account.sh
if [[ -n "$ACCOUNTS_BLOCK" ]]; then
    cat > "$HOME/bin/set-git-account.sh" << 'HEADER'
#!/bin/zsh

typeset -A GIT_ACCOUNTS
GIT_ACCOUNTS=(
HEADER
    echo -e "$ACCOUNTS_BLOCK" >> "$HOME/bin/set-git-account.sh"
    cat >> "$HOME/bin/set-git-account.sh" << 'FOOTER'
)

ORIGIN_URL=$(git remote get-url origin 2>/dev/null)
if [[ $? -ne 0 ]]; then
    return 0
fi

if [[ "$ORIGIN_URL" =~ git@([^:]+): ]]; then
    SSHHOST="${match[1]}"
else
    return 0
fi

if [[ -n "${GIT_ACCOUNTS[$SSHHOST]}" ]]; then
    IFS="|" read GIT_USER GIT_EMAIL <<< "${GIT_ACCOUNTS[$SSHHOST]}"
    git config user.name  "$GIT_USER"
    git config user.email "$GIT_EMAIL"
    echo "Auto Git account: $GIT_USER <$GIT_EMAIL> ($SSHHOST)"
fi

return 0
FOOTER
    chmod +x "$HOME/bin/set-git-account.sh"
    info "Generated bin/set-git-account.sh"
else
    warn "No accounts added. You can edit ~/bin/set-git-account.sh and ~/.ssh/config later."
    cp "$DOTFILES_DIR/bin/set-git-account.sh" "$HOME/bin/set-git-account.sh"
    chmod +x "$HOME/bin/set-git-account.sh"
fi

fi # end SSH + Git accounts

# -----------------------------------------------------------
section "7/9 - Docker + Docker Compose"
# -----------------------------------------------------------
if command -v docker &>/dev/null; then
    info "Docker already installed: $(docker --version)"
else
    if ask "Install Docker + Docker Compose?"; then
        curl -fsSL https://get.docker.com | sudo sh
        sudo apt-get install -y -qq docker-compose-plugin
        sudo usermod -aG docker "$USER"
        info "Docker + Docker Compose installed"
        warn "Run 'newgrp docker' or open a new terminal/SSH session to use Docker without sudo"
    fi
fi

# -----------------------------------------------------------
section "8/9 - Optional tools"
# -----------------------------------------------------------

# nvm
if [ ! -d "$HOME/.nvm" ]; then
    if ask "Install nvm (Node Version Manager)?"; then
        curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.1/install.sh | bash
        info "nvm installed"
    fi
else
    info "nvm already installed"
fi

# uv
if ! command -v uv &>/dev/null; then
    if ask "Install uv (Python package manager)?"; then
        curl -LsSf https://astral.sh/uv/install.sh | sh
        info "uv installed"
    fi
else
    info "uv already installed"
fi

# Miniconda
if [ ! -d "$HOME/miniconda3" ]; then
    if ask "Install Miniconda?"; then
        curl -fsSL https://repo.anaconda.com/miniconda/Miniconda3-latest-Linux-x86_64.sh -o /tmp/miniconda.sh
        bash /tmp/miniconda.sh -b -p "$HOME/miniconda3"
        rm /tmp/miniconda.sh
        "$HOME/miniconda3/bin/conda" init zsh
        info "Miniconda installed"
    fi
else
    info "Miniconda already installed"
fi

# -----------------------------------------------------------
section "9/9 - Summary"
# -----------------------------------------------------------
echo ""
info "Dev setup complete!"
info "Run 'exec zsh' or open a new terminal to start."
echo ""
warn "Don't forget to add your SSH public keys to GitHub:"
warn "  Settings -> SSH and GPG keys -> New SSH key"
