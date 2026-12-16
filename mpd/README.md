# MPD + MPC

- [MPD](https://www.musicpd.org/) - Music Player Daemon (server)
- [MPC](https://www.musicpd.org/clients/mpc/) - CLI client for MPD

## Install

```bash
brew install mpd mpc
```

## Directory structure

```
~/Music/lossless/
├── artist-or-album/
│   ├── track.flac
│   └── track.wav
└── ...
```

Config and state files live in `~/.config/mpd/`.
The `mpd.conf` there is a symlink to `~/.dotfiles/mpd/mpd.conf`.

## Start / stop

```bash
# Start MPD manually
pkill mpd
mpd ~/.config/mpd/mpd.conf

# Start via brew (auto-start on login)
brew services start mpd
brew services stop mpd
brew services restart mpd
```

## Check server status

```bash
# Check if MPD process is running
ps aux | grep mpd | grep -v grep

# Check status via mpc
mpc status

# Check if port 6600 is listening
lsof -i :6600
```

## Database

```bash
# Scan and index music library
mpc update

# Force full rescan (after moving/renaming files)
brew services stop mpd
rm -f ~/.config/mpd/database ~/.config/mpd/state ~/.config/mpd/sticker.sql
brew services start mpd
mpc update
```

## Playback

```bash
# Browse library
mpc ls
mpc ls <dir>

# Add and play
mpc clear
mpc add <dir/file>
mpc play

# Controls
mpc pause
mpc stop
mpc next
mpc prev
mpc status

# Volume (0-100)
mpc volume 80
```

## Audio quality

Music library targets **FLAC / WAV at 44.1kHz 16-bit** (CD lossless).
Output goes through macOS CoreAudio via the built-in analog output.
CoreAudio uses 32-bit Float internally - this is expected and does not degrade quality.

When switching to a USB DAC (e.g. Audioengine A2+ via Micro USB):

1. Set `device` in `mpd.conf` `audio_output` block to match the DAC name.
2. Open Audio MIDI Setup and set the DAC format to `44100 Hz / 2ch 16-bit Integer` for bit-perfect output.
3. Change `mixer_type` to `none` to bypass software volume and achieve full bit-perfect chain.

## Remote control from another machine

MPD server runs on Mac Mini at `$MAC_MINI_HOST:$MPD_PORT`.
Both values come from `zsh/local.zsh`, which is not committed (see `zsh/local.zsh.example`).
Both machines must be on the same WiFi network.

**One-off command:**

```bash
MPD_HOST=$MAC_MINI_HOST mpc status
```

**Permanent - add to `~/.zshrc` or `zsh/media.zsh`:**

```bash
export MPD_HOST=$MAC_MINI_HOST
export MPD_PORT=6600
```

After exporting, `mpc` commands work as normal without any extra flags.

## Zsh aliases

See `zsh/media.zsh`.
