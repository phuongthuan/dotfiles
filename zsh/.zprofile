# Nix sets ZSH to its own Oh My Zsh (darwin/system.nix). Other machines use the cloned copy.
export ZSH="${ZSH:-$HOME/.oh-my-zsh}"

export EDITOR="nvim"
export REACT_EDITOR="nvim"
export NVIM_CONFIG_DIR="$HOME/.config/nvim"
export DOTFILES="$HOME/.dotfiles"
export PERSONAL_NOTES="$HOME/Documents/Notes"
export ICLOUD_DRIVE="$HOME/Library/Mobile Documents/com~apple~CloudDocs"
export ICLOUD_DRIVE_OBSIDIAN_DIR="$HOME/Library/Mobile Documents/iCloud~md~obsidian/Documents/Notes"

# set XDG config home
export XDG_CONFIG_HOME="$HOME/.config"

# secret env
export SECRET_ENV_FILE="$HOME/.dotfiles/zsh/secret.zsh"

# add Ruby Gem executables directory to PATH
export PATH="$HOME/.local/share/mise/installs/ruby/3.1.4/bin:$PATH"

# bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"

# herocli
export PATH=$PATH:$HOME/.local/bin

# maestro CLI, installed by hand into ~/.maestro (not Nix) to track the latest release
export PATH=$PATH:$HOME/.maestro/bin

# opencode
export PATH=$HOME/.opencode/bin:$PATH

# java JDK: resolve the installed JDK 17 instead of hardcoding a vendor path.
# Unset when no JDK 17 is installed, so tools that need JAVA_HOME fail clearly rather than on a stale path.
if _jdk17=$(/usr/libexec/java_home -v 17 2>/dev/null); then
  export JAVA_HOME="$_jdk17"
else
  unset JAVA_HOME
fi
unset _jdk17

# android SDK
export ANDROID_SDK_ROOT="$HOME/Library/Android/sdk"
export PATH="$ANDROID_SDK_ROOT/emulator:$ANDROID_SDK_ROOT/platform-tools:$PATH"

# Added by LM Studio CLI (lms)
export PATH="$PATH:$HOME/.lmstudio/bin"
