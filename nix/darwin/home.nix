{ config, dotfilesDir, ... }:
let
  link = path: config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/${path}";
in
{
  # User files that only make sense on macOS.
  home.file = {
    ".config/aerospace".source = link "aerospace";
    ".config/karabiner".source = link "karabiner";

    # Only the config file is linked. The directory also holds the MPD database and playlists.
    # The output is macOS CoreAudio, so this config does not carry over to Linux.
    ".config/mpd/mpd.conf".source = link "mpd/mpd.conf";
  };
}
