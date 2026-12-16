# espanso

Text expansion configuration for macOS.
nix-darwin installs Espanso (`nix/darwin/system.nix`), and Home Manager links these files into place (`nix/darwin/home.nix`).

## Layout

- `config/default.yml`: global settings. Options not set in this file use Espanso's defaults.
- `match/base.yml`: triggers and their replacements.

Both files are linked into `~/Library/Application Support/espanso/`.
The links point into this repo, so editing a file here changes the live config.

## Reload after editing

In testing, Espanso did not pick up edits made through these symlinks.
After editing `match/base.yml` or `config/default.yml`, restart Espanso:

```sh
espanso restart
```

Check that it is running and read its log:

```sh
espanso status
espanso log
```

If `espanso restart` fails with a `launchctl` error, the launch agent may be disabled.
Enable it, then bootstrap it:

```sh
launchctl enable gui/$(id -u)/com.federicoterzi.espanso
launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/com.federicoterzi.espanso.plist
```

## Secrets

Secrets are never stored in this repo.
A trigger that needs a secret reads one key from the EH credentials file when the trigger is used:

```yaml
matches:
  - trigger: ':secret'
    replace: '{{value}}'
    vars:
      - name: value
        type: shell
        params:
          cmd: "/usr/bin/grep -E '^KEY_NAME=' /Users/thuan/p/eh/.secrets/credentials.env | /usr/bin/cut -d= -f2-"
```

Rules for these commands:

- Use absolute paths such as `/usr/bin/grep`.
  Espanso runs under launchd and does not load your shell profile.
- Values in the credentials file must not contain quotes.
  The `cut` command does not remove them.
- Do not set `debug: true` on a variable that reads a secret.

To add a new secret:

1. Add `KEY=value` to `/Users/thuan/p/eh/.secrets/credentials.env`.
2. Add a trigger to `match/base.yml` with a `shell` variable that greps `^KEY=`.
3. Run `espanso restart`.
4. Test the trigger in a normal text field.

## Limits

- Espanso does not work while macOS secure input is on, for example in a password field.
  Test in a normal text field.
- Espanso needs Accessibility and Input Monitoring permission in System Settings.

## References

- [Espanso documentation](https://espanso.org/docs/)
