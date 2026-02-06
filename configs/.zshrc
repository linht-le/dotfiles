# >>> oh-my-zsh setup >>>

export ZSH="$HOME/.oh-my-zsh"

ZSH_THEME="bureau"

plugins=(git docker docker-compose extract zsh-autosuggestions zsh-syntax-highlighting)

source $ZSH/oh-my-zsh.sh

# Turn off bracketed paste when copy-paste
unset zle_bracketed_paste

# <<< oh-my-zsh setup <<<

# >>> nvm setup >>>
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"  # This loads nvm
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"  # This loads nvm bash_completion
# <<< nvm setup <<<

# >>> uv setup >>>
[ -f "$HOME/.local/bin/env" ] && . "$HOME/.local/bin/env"
# <<< uv setup <<<

# >>> git account auto switch >>>
cd() {
    builtin cd "$@" || return
    source ~/bin/set-git-account.sh
}
# <<< git account auto switch <<<
