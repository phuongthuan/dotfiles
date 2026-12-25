# Start MPD server
alias mds="pkill mpd 2>/dev/null; sleep 1; mpd --no-daemon --verbose ~/.config/mpd/mpd.conf; echo ' MPD Server was started  ';"

# Kill MPD server
alias mdk="mpd --kill ~/.config/mpd/mpd.conf; echo ' Killed mpd server 🔻 ';"

alias mps='mpc status'
alias mpn='mpc next'
alias mpl='mpc playlist'
alias mpt='mpc toggle'

# Extract audio(.mp3) from a Youtube video
# Run `brew install yt-dlp` first
ydl() {
  if [ -z "$1" ]; then
    echo "Please provide a Youtube video URL 🔴"
    return 1
  fi

  URL="$1"
  FILENAME="$2"
  OUTPUT=""

  if [ -n "$FILENAME" ]; then
    OUTPUT="$HOME/Music/$FILENAME.%(ext)s"
  else
    # Default to ~/Music/<video-title>.mp3
    OUTPUT="$HOME/Music/%(title)s.%(ext)s"
  fi

  echo -e "\n\033[32mExtracting audio from "$URL" ... \033[0m\n"

  if ! yt-dlp \
    --extract-audio \
    --audio-format mp3 \
    --embed-thumbnail \
    --add-metadata \
    --cookies-from-browser chrome \
    --no-warnings \
    --no-progress \
    -o "$OUTPUT" \
    "$URL"; then
    echo -e "\n\033[31mFailed to extract audio from $URL ❌\033[0m"
    return 1
  fi

  echo -e "\033[32mDownload $FILENAME.mp3 completed! \033[0m"

  echo -e "\033[32mUpdating mpd database ... \033[0m\n"
  # Update mpd database after downloading
  mpc update
}

music() {
  # Stop the current playlist
  if ! mpc clear; then
    echo "\n\033[31mFailed to clear the current playlist\033[0m"
    return 1
  fi

  # Load the specified playlist or the default playlist if none is provided
  if [ -z "$1" ]; then
    if ! mpc load "peace"; then
      echo "\n\033[31mFailed to load the default playlist 'peace'\033[0m"
      return 1
    fi
  else
    if ! mpc load "$1"; then
      echo "\n\033[31mFailed to load the playlist '$1'\033[0m"
      return 1
    fi
  fi

  mpc play

  echo "\n\033[32mStart playing music ... \033[0m\n"
}

mca() {
  if [ -z "$1" ]; then
    echo -e "\033[31mPlease provide song path ❗\033[0m"
    return 1
  fi
  mpc add "$1"
}

# Play all songs in a folder: plf [folder_name]
# Default folder is "us-uk" if no argument is provided
plf() {
  local folder="${1:-us-uk}"

  # Verify folder exists in MPD database
  local count
  count="$(mpc search filename "$folder" 2>/dev/null | wc -l | tr -d ' ')"

  if [ "$count" -eq 0 ]; then
    echo -e "\033[31mNo songs found in '$folder' 󰝛  \033[0m"
    return 1
  fi

  # Add entire folder in one command (fast, no per-song noise)
  mpc -q clear
  mpc -q add "$folder/"

  mpc play
  echo -e "\n\033[32mPlaying $count songs from '$folder' ... 󰽰 󰎈 󰽴 \033[0m\n"
}

# Play a song from current playlist or database: pls <song_name>
# Search is case-insensitive and matches against file path and title tags
pls() {
  if [ -z "$1" ]; then
    echo -e "\033[31mPlease provide a song name ❗\033[0m\n"
    return 1
  fi

  # Search in current playlist by file path then by title tag
  # Use -F (fixed string) to avoid regex issues with parentheses in filenames
  # Use %position% to get the playlist index directly (avoids line-number mismatch)
  song_index="$(mpc playlist -f '%position% %file%' | rg -iF "$1" | awk '{print $1}' | head -n1)"
  if [ -z "$song_index" ]; then
    song_index="$(mpc playlist -f '%position% %title%' | rg -iF "$1" | awk '{print $1}' | head -n1)"
  fi

  # Found in current playlist - play it
  if [ "$song_index" ]; then
    echo -e "\n\033[32mPlaying song ... 󰽰 󰎈 󰽴 \033[0m\n"
    mpc -q play "$song_index"
    mpc status
    return 0
  fi

  # Not found - search in database and add to playlist
  echo -e "\n\033[32m'$1' not found in current playlist, searching in database ... 󰲸 \033[0m"

  song_file="$(mpc search title "$1" | head -n1)"
  if [ -z "$song_file" ]; then
    song_file="$(mpc search filename "$1" | head -n1)"
  fi

  if [ -z "$song_file" ]; then
    echo -e "\n\033[31m'$1' not found in the database 󰝛  \033[0m"
    return 1
  fi

  mpc add "$song_file"

  # Find position by file path using -F (safe with parentheses and special chars)
  song_index2="$(mpc playlist -f '%position% %file%' | rg -F "$song_file" | awk '{print $1}' | head -n1)"

  if [ "$song_index2" ]; then
    echo -e "\033[32mFound a song, playing ... 󰽰 󰎈 󰽴 \033[0m\n"
    mpc -q stop
    mpc -q play "$song_index2"
    mpc status
    return 0
  fi
}

# Mute / unmute system sound
# Usage: sound [on|off] - on unmutes, off mutes; toggles if no argument given
sound() {
  case "$1" in
  on)
    osascript -e 'set volume output muted false'
    echo -e "\033[32mSound ON 🔊\033[0m"
    ;;
  off)
    osascript -e 'set volume output muted true'
    echo -e "\033[32mSound OFF 🔇\033[0m"
    ;;
  *)
    local is_muted
    is_muted=$(osascript -e 'output muted of (get volume settings)')
    if [ "$is_muted" = "true" ]; then
      osascript -e 'set volume output muted false'
      echo -e "\033[32mSound ON 🔊\033[0m"
    else
      osascript -e 'set volume output muted true'
      echo -e "\033[32mSound OFF 🔇\033[0m"
    fi
    ;;
  esac
}

# Rename last recoding video
rlv() {
  # Get the latest recording video
  latest=$(ls -t ~/Pictures/screenshots/*.mov | head -n 1)

  if [[ -n "$latest" ]]; then
    mv "$latest" ~/Pictures/screenshots/$1.mov
    echo -e "\033[32mRenamed recoding video ❕ \033[0m"
  else
    echo -e "\033[31mNo recording video found ❌\033[0m"
    return 1
  fi
}

# Rename last screenshot
rls() {
  # Get the latest recording video
  latest=$(ls -t ~/Pictures/screenshots/*.png | head -n 1)

  if [[ -n "$latest" ]]; then
    mv "$latest" ~/Pictures/screenshots/$1.png
    echo -e "\033[32mRenamed screenshot ❕ \033[0m"
  else
    echo -e "\033[31mNo screenshot found ❌\033[0m"
    return 1
  fi
}
