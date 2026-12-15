# macOS-only login environment. Sourced from .zprofile when $OSTYPE is darwin*.

# iCloud Drive
export ICLOUD_DRIVE="$HOME/Library/Mobile Documents/com~apple~CloudDocs"
export ICLOUD_DRIVE_OBSIDIAN_DIR="$HOME/Library/Mobile Documents/iCloud~md~obsidian/Documents/Notes"

# Homebrew
eval "$(/opt/homebrew/bin/brew shellenv)"

# opencode
export PATH=$HOME/.opencode/bin:$PATH

# java JDK
export JAVA_HOME="/Library/Java/JavaVirtualMachines/zulu-17.jdk/Contents/Home"

# android SDK
export ANDROID_SDK_ROOT="$HOME/Library/Android/sdk"
export PATH="$ANDROID_SDK_ROOT/emulator:$ANDROID_SDK_ROOT/platform-tools:$PATH"

# postgresql@16
export PATH="/opt/homebrew/opt/postgresql@16/bin:$PATH"

# Added by LM Studio CLI (lms)
export PATH="$PATH:$HOME/.lmstudio/bin"
