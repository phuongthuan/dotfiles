{
  config,
  lib,
  dotfilesDir,
  ...
}:
let
  link = path: config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/${path}";

  # Every script in bin/ is linked into ~/.local/bin. Add a name here when you add a script to bin/.
  # The list is explicit because pure flake evaluation cannot read the bin/ directory.
  binScripts = [
    "capture-area"
    "capture-win"
    "mac-backup-drive"
    "keep-awake"
    "compress-video"
  ];
  binLinks = lib.listToAttrs (
    map (name: {
      name = ".local/bin/${name}";
      value.source = link "bin/${name}";
    }) binScripts
  );
in
{
  # macOS saves screenshots to a folder that must exist (system.defaults.screencapture.location).
  home.activation.createScreenshotsDir = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run mkdir -p "$HOME/Pictures/Screenshots"
  '';

  # User files that only make sense on macOS.
  home.file = binLinks // {
    ".config/aerospace".source = link "aerospace";
    ".config/karabiner".source = link "karabiner";

    # Only the config file is linked. The directory also holds the MPD database and playlists.
    # The output is macOS CoreAudio, so this config does not carry over to Linux.
    ".config/mpd/mpd.conf".source = link "mpd/mpd.conf";

    # Espanso reads these two files. Its match/packages directory is runtime state and is not managed here.
    "Library/Application Support/espanso/config/default.yml".source = link "espanso/config/default.yml";
    "Library/Application Support/espanso/match/base.yml".source = link "espanso/match/base.yml";
  };
}
