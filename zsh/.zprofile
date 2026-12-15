export ZSH="$HOME/.oh-my-zsh"

export EDITOR="nvim"
export REACT_EDITOR="nvim"
export NVIM_CONFIG_DIR="$HOME/.config/nvim"
export DOTFILES="$HOME/.dotfiles"
export PERSONAL_NOTES="$HOME/Documents/Notes"

# set XDG config home
export XDG_CONFIG_HOME="$HOME/.config"

# secret env
export SECRET_ENV_FILE="$HOME/.dotfiles/zsh/secret.zsh"

# add Ruby Gem executables directory to PATH
export PATH="$HOME/.local/share/mise/installs/ruby/3.1.4/bin:$PATH"

# bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"

# platform-specific login environment (macOS: Homebrew, JDK, Android SDK, PostgreSQL, iCloud)
case "$OSTYPE" in
  darwin*) . "$HOME/.config/zsh/platform/darwin-profile.zsh" ;;
esac

# tmux
export TMUX_CONF="$HOME/.config/tmux/tmux.conf"

# herocli
export PATH=$PATH:$HOME/.local/bin
