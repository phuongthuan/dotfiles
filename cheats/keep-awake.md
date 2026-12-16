# Keep the MacBook awake with the lid closed

Use `keep-awake` to stop the MacBook from sleeping when its lid is closed.
This helps when the MacBook shares a monitor through a KVM switch and you still need to reach it over SSH or Herdr.

## Install

Clone or pull this repo on the MacBook, then link the script into `~/.local/bin`:

```bash
mkdir -p ~/.local/bin
ln -s ~/p/dotfiles/bin/keep-awake ~/.local/bin/keep-awake
```

Check that the command is on `PATH`:

```bash
command -v keep-awake
```

## Usage

```bash
keep-awake on      # before closing the lid
keep-awake off     # when you no longer need it
keep-awake status  # show the current state
```

`on` and `off` ask for your sudo password, because they change a power setting.
`status` reads the `SleepDisabled` line from `pmset -g`.

## Notes

Use `on` only while the MacBook is plugged in.
On battery, a closed lid keeps the Mac running and drains the battery.
Running `on` on battery prints a warning but still turns the setting on.

With the lid closed, the Mac can get hot.
Keep it somewhere with airflow, and never put it inside a bag.

The setting stays in place until you run `keep-awake off`.
Run `keep-awake status` after a restart to check it.

## Uninstall

```bash
keep-awake off
rm ~/.local/bin/keep-awake
```
