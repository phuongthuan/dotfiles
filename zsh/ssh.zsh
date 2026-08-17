# ~/.config/zsh/ssh.zsh
# SSH utilities for controlling Mac Mini and remote operations

# =============================================================================
# File transfer
# =============================================================================

send() {
  # Check arguments
  if [[ $# -lt 2 ]]; then
    echo "Usage: send <source> <remote:path>"
    echo ""
    echo "Examples:"
    echo "  send ~/Downloads/Adele mac-mini:~/Music/lossless"
    echo "  send github-recovery-codes.txt mac-mini:~/Desktop"
    return 1
  fi

  local source="$1"
  local dest="$2"

  # Validate source exists
  if [[ ! -e "$source" ]]; then
    echo "Error: Source not found: $source"
    return 1
  fi

  # Validate destination format (must have remote:path)
  if [[ ! "$dest" =~ ^[^:]+:.+ ]]; then
    echo "Error: Invalid destination format. Use: remote:path"
    echo "Example: mac-mini:~/Desktop"
    return 1
  fi

  echo "📤 Sending: $source"
  echo "   → $dest"
  echo ""

  # Use rsync for both files and folders
  rsync -avzP \
    --delete-after \
    "$source" "$dest" && echo "✅ Success!" || echo "❌ Failed!"
}

# =============================================================================
# Mac Mini shortcuts
# =============================================================================

send_mac_mini() {
  if [[ $# -lt 2 ]]; then
    echo "Usage: send_mac_mini <folder> <source>"
    echo ""
    echo "Examples:"
    echo "  send_mac_mini Downloads my-file.txt"
    echo "  send_mac_mini Music/lossless Adele"
    echo "  send_mac_mini Desktop github-recovery-codes.txt"
    return 1
  fi

  local folder="$1"
  local source="$2"
  local dest="mac-mini:~/$folder"

  # If source is relative path, try to find it in common locations
  if [[ ! -e "$source" ]]; then
    if [[ -e "$HOME/$source" ]]; then
      source="$HOME/$source"
    elif [[ -e "$HOME/Downloads/$source" ]]; then
      source="$HOME/Downloads/$source"
    else
      echo "Error: Source not found: $source"
      return 1
    fi
  fi

  # Use existing send function
  send "$source" "$dest"
}

# =============================================================================
# Add more SSH functions here later
# =============================================================================
# control_mac_mini() { ... }
# restart_service() { ... }
