# herdr

Nix links `config.toml` to `~/.config/herdr/config.toml` (see `nix/common/home.nix`).

## Mac mini as a saved machine

One herdr window on the MacBook shows both the local workspaces and the Mac mini workspaces.
The Mac mini runs its own herdr server, so its agents and panes keep running when the MacBook disconnects.

This repo is public.
Keep the real address and username in `zsh/local.zsh` and `~/.ssh/config`, never in this file.

## Setup (once)

On the Mac mini:

1. Turn on Remote Login in System Settings > General > Sharing.
2. Stop it from sleeping in System Settings > Energy, because a sleeping Mac drops off the network.

On the MacBook:

1. Add an SSH alias to `~/.ssh/config`.
   The helpers in `zsh/ssh.zsh` and `nvim/lua/mpc.lua` run `ssh mac-mini`, so they need it too.

   ```sshconfig
   Host mac-mini
     HostName <address>
     User <user>
   ```

2. Install your public key, so herdr can reconnect in the background without a password prompt.

   ```bash
   ssh-copy-id mac-mini
   ssh-add --apple-use-keychain ~/.ssh/id_ed25519   # only if the key has a passphrase
   ssh mac-mini                                     # must log in without a password
   ```

3. Save the machine.
   Run this in an interactive terminal, because herdr may ask before it installs or replaces anything.

   ```bash
   herdr machine add mac-mini --label mac-mini
   ```

The value of `HostName` decides where the connection works from.

| Address              | Works from        | Variable in `zsh/local.zsh` |
| -------------------- | ----------------- | --------------------------- |
| LAN IP               | Home network only | `MAC_MINI_HOST`             |
| Tailscale IP or name | Anywhere          | `MAC_MINI_TAILSCALE_HOST`   |

Tailscale must be signed in to the same tailnet on both Macs.

## Daily use

### In the herdr window

- Click the Mac mini, or one of its workspaces, in the sidebar.
  Your input then goes to the Mac mini.
- With the keyboard, press `` ` `` then `w`, move with Up and Down, and press Enter.
  Press Enter before any other shortcut, so that the shortcut does not act on the wrong machine.
- A dimmed workspace is a cached copy from before the connection dropped.

### From the CLI

These commands need no open herdr window.

```bash
herdr --machine mac-mini workspace list
herdr --machine mac-mini pane list
herdr --machine mac-mini agent list
herdr --machine mac-mini agent prompt <agent-name> "Reply with your status." --wait --timeout 120000
```

- A command without `--machine` acts on the current machine, even while the sidebar shows the Mac mini.
- Both machines can have a pane called `w1:p1`, so take IDs from a call with the same `--machine`.
- The herdr server on the Mac mini must already be running.
- Local management commands, such as `herdr status`, do not work with `--machine`.
- Do not combine `--machine` with `--session` or `--remote`.

## Turn the profile off and on

Disable the profile when the Mac mini stays off for a while, so herdr stops retrying.
The profile is kept, and nothing on the Mac mini changes.

```bash
herdr machine list                  # shows the profile ID
herdr machine disable <profile-id>
herdr machine enable <profile-id>
```

`disable`, `enable`, `rename` and `remove` take the profile ID, not the label.
No command edits the address of a profile, so remove it and add it again.

## Troubleshooting

| Sidebar shows  | Meaning                        | What to do                                     |
| -------------- | ------------------------------ | ---------------------------------------------- |
| `reconnecting` | Mac mini off, asleep or unseen | Wake it. Herdr retries at most 2 minutes apart |
| `! auth`       | SSH authentication failed      | `herdr machine reconnect mac-mini`             |
| `! error`      | Another problem                | Click the badge and run the command it shows   |

Check in this order:

```bash
/Applications/Tailscale.app/Contents/MacOS/Tailscale status   # is the Mac mini online?
ssh mac-mini                                                  # plain SSH must work first
herdr machine status mac-mini --json                          # fresh check, never prompts
```

A background reconnect never starts, installs or updates a herdr server.
If the server is not running, for example after a restart, run `herdr --remote mac-mini` once.
When herdr offers to replace a running server, remember that this stops its pane processes.

Reference: [Connecting machines](https://herdr.dev/tui/docs/connecting-machines/).
