{
  config,
  lib,
  dotfilesDir,
  ...
}:
let
  link = path: config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/${path}";
in
{
  # macOS saves screenshots to a folder that must exist (system.defaults.screencapture.location).
  home.activation.createScreenshotsDir = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run mkdir -p "$HOME/Pictures/Screenshots"
  '';

  # User files that only make sense on macOS.
  home.file = {
    ".config/aerospace".source = link "aerospace";
    ".config/karabiner".source = link "karabiner";

    # Screenshot scripts bound to F1 and F2 in karabiner. ~/.local/bin stays a real directory.
    ".local/bin/capture-area".source = link "bin/capture-area";
    ".local/bin/capture-win".source = link "bin/capture-win";

    # Only the config file is linked. The directory also holds the MPD database and playlists.
    # The output is macOS CoreAudio, so this config does not carry over to Linux.
    ".config/mpd/mpd.conf".source = link "mpd/mpd.conf";

    # Espanso reads these two files. Its match/packages directory is runtime state and is not managed here.
    "Library/Application Support/espanso/config/default.yml".source = link "espanso/config/default.yml";
    "Library/Application Support/espanso/match/base.yml".source = link "espanso/match/base.yml";
  };
}
