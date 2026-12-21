{
  config,
  lib,
  pkgs,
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
    "claude-backup-drive"
    "keep-awake"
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

  # Daily encrypted backup of Claude Code memories and prompt history to Google Drive for Desktop
  # (bin/claude-backup-drive). launchd agents get a minimal PATH, so age comes from the Nix store.
  launchd.agents.claude-backup-drive = {
    enable = true;
    config = {
      # Start bash directly. macOS checks Full Disk Access for the launched program, and a script
      # started through its shebang is not covered by the grant given to /bin/bash.
      ProgramArguments = [
        "/bin/bash"
        "${config.home.homeDirectory}/.local/bin/claude-backup-drive"
      ];
      StartCalendarInterval = [
        {
          Hour = 12;
          Minute = 0;
        }
        {
          Hour = 18;
          Minute = 0;
        }
      ];
      EnvironmentVariables.PATH = "${pkgs.age}/bin:/usr/bin:/bin";
      StandardOutPath = "${config.home.homeDirectory}/Library/Logs/claude-backup-drive.log";
      StandardErrorPath = "${config.home.homeDirectory}/Library/Logs/claude-backup-drive.log";
    };
  };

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
