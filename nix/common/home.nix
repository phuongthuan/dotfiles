{
  config,
  lib,
  pkgs,
  username,
  home,
  dotfilesDir,
  ...
}:
let
  # Out-of-store symlinks point at the live repo, so edits apply without a rebuild.
  link = path: config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/${path}";

  # EH repos under ~/p/eh that get a personal CLAUDE.local.md. The file lives in the agents repo
  # at eh/<repo>/CLAUDE.local.md. Add a repo here and create that file together.
  ehRepos = [
    "code-push-server"
    "eh-mobile-pro"
    "employment-hero"
    "feature-flag-api"
    "frontend-core"
    "notification-gateway-service"
  ];
  ehLocalClaude = lib.listToAttrs (
    map (
      repo:
      lib.nameValuePair "p/eh/${repo}/CLAUDE.local.md" {
        source = config.lib.file.mkOutOfStoreSymlink "${home}/p/agents/eh/${repo}/CLAUDE.local.md";
      }
    ) ehRepos
  );
in
{
  # Shared user files. macOS-only files live in darwin/.
  home = {
    inherit username;
    homeDirectory = home;
    # Latest released Home Manager state version, for a fresh install.
    stateVersion = "26.11";

    packages = with pkgs; [
      # LSP servers for nvim (lsp/*.lua, vim.lsp.enable in plugin/lsp.lua).
      bash-language-server
      basedpyright
      bat
      bitwarden-cli
      cocoapods
      curl
      defaultbrowser
      fd
      ffmpeg
      fzf
      gh
      git
      gitleaks
      go
      herdr
      imagemagick
      jq
      libyaml
      lua-language-server
      macmon
      mermaid-cli
      # Nix language server (nvim/lsp/nil_ls.lua).
      nil
      mise
      mpc
      mpd
      mpv
      # oathtool: check TOTP codes against an MFA secret before storing it.
      oath-toolkit
      # Formatters for conform.nvim (nvim/plugin/format.lua).
      kulala-fmt
      # Also used by claude/hooks/notes-markdown-tables.sh, which needs `--write`.
      prettier
      prettierd
      rubocop
      ruff
      shfmt
      stylua
      # Neovim 0.12 with built-in vim.pack. Upgrade with `nix flake update nixpkgs`, then switch.
      neovim
      nixfmt
      # Python with openpyxl, used by the xls-viewer.nvim plugin (python_cmd = 'python3').
      # pyotp: TOTP codes for manage-permission skills (scripts/totp.sh).
      (python3.withPackages (ps: [
        ps.openpyxl
        ps.pyotp
      ]))
      # Encrypts the Claude Code backup before it is copied to Google Drive (bin/mac-backup-drive).
      age
      ripgrep
      rtk
      ruby-lsp
      starship
      tealdeer
      tree
      # CLI used by nvim-treesitter (main branch) to build parsers; needs 0.26.1+.
      tree-sitter
      typescript-language-server
      watchman
      wget
      yaml-language-server
      yt-dlp
      # zbarimg: read the QR code from a Google Authenticator export.
      zbar
      zoxide
    ];

    file = {
      # ~/.dotfiles is referenced by zprofile (SECRET_ENV_FILE, DOTFILES).
      ".dotfiles".source = config.lib.file.mkOutOfStoreSymlink dotfilesDir;

      ".zshenv".source = link "zsh/zshenv";
      # ~/.zprofile, ~/.zshrc and ~/.gitconfig are not linked here. They are regular files that also hold
      # blocks written by Aikido Endpoint Protection. Each one sources the repo config instead (see README).
      ".gitignore".source = link ".gitignore";
      ".tool-versions".source = link ".tool-versions";

      # Global git ignore (git reads it from $XDG_CONFIG_HOME/git/ignore when core.excludesFile is unset).
      # Keeps the per-repo CLAUDE.local.md files out of every EH repo's git status.
      ".config/git/ignore".source = link "git/ignore";

      ".config/zsh".source = link "zsh";
      ".config/nvim".source = link "nvim";
      ".config/ghostty".source = link "ghostty";
      ".config/starship".source = link "starship";

      # Link only config files. These directories also hold runtime state (sockets, logs, database).
      ".config/herdr/config.toml".source = link "herdr/config.toml";

      # Claude Code user settings, hooks and status line live in the agents repo, which is private.
      # Edits made by Claude Code write through the link.
      ".claude/settings.json".source =
        config.lib.file.mkOutOfStoreSymlink "${home}/p/agents/claude/settings.json";

      # Status line script, referenced by statusLine in settings.json.
      ".claude/statusline.sh".source =
        config.lib.file.mkOutOfStoreSymlink "${home}/p/agents/claude/statusline.sh";

      # Agent instructions live in the agents repo. Both names point at the same file.
      ".claude/CLAUDE.md".source =
        config.lib.file.mkOutOfStoreSymlink "${home}/p/agents/personal-instructions.md";
      "AGENTS.md".source =
        config.lib.file.mkOutOfStoreSymlink "${home}/p/agents/personal-instructions.md";

      # Personal slash commands live in the agents repo, available in every project.
      ".claude/commands".source = config.lib.file.mkOutOfStoreSymlink "${home}/p/agents/commands";

      # herdr agent skill, printed by the herdr binary so it matches the installed version.
      # https://herdr.dev/tui/docs/agent-skill/
      ".claude/skills/herdr/SKILL.md".source = pkgs.runCommand "herdr-agent-skill" { } ''
        ${pkgs.herdr}/bin/herdr --skill > $out
      '';
    }
    # Personal CLAUDE.local.md per EH repo, symlinked from the agents repo.
    // ehLocalClaude;
  };

  # ~/.claude/skills stays a real directory: other tools write into it (aikido-device-protection, synced).
  # Only the personal skills in the agents repo are linked into it, one symlink per skill.
  # New skills appear after the next darwin-rebuild switch.
  home.activation.linkClaudeSkills = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    skillsSrc="${home}/p/agents/skills"
    skillsDst="$HOME/.claude/skills"
    # Generated by other tools, or provided by Nix (herdr), so not linked from the agents repo.
    skipSkills="aikido-device-protection herdr"

    run mkdir -p "$skillsDst"
    for entry in "$skillsSrc"/*; do
      # -e follows symlinks, so broken links in the agents repo are skipped.
      [ -e "$entry" ] || continue
      name=$(basename "$entry")
      case " $skipSkills " in
        *" $name "*) continue ;;
      esac
      target="$skillsDst/$name"
      if [ -e "$target" ] && [ ! -L "$target" ]; then
        echo "linkClaudeSkills: skipping $target, it is not a symlink" >&2
        continue
      fi
      run ln -sfn "$entry" "$target"
    done
  '';

  programs.home-manager.enable = true;
}
