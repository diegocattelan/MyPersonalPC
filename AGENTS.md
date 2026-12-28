# Local Configuration Notes

This file is the single local `AGENTS.md` for this home directory. Keep project
or configuration notes here instead of scattering additional `AGENTS.md` files
under subdirectories.

## Operating Workflow

When the user asks Codex to change the local environment, treat the change as a
dotfiles/configuration change unless there is a clear reason not to.

For each environment change:

- make the requested change in the live home directory first
- update this `~/AGENTS.md` when the change creates new conventions, workflows,
  shortcuts, or maintenance notes
- add or update the affected files in chezmoi before finishing
- verify with the relevant tool, for example `niri validate` for niri changes
- commit and push the chezmoi repository automatically unless the user asks not
  to
- summarize the live files changed, the chezmoi source files updated, and the
  pushed commit

Shell scripts in dotfiles should run under Bash on macOS as well as Linux unless
they are explicitly Linux-only. Prefer POSIX-compatible shell where practical.
When behavior differs by OS, use a small routing function and put the divergent
logic in clearly named functions such as `*_linux` and `*_macos`; Linux-only
maintenance scripts should no-op explicitly on macOS rather than failing on
missing Linux paths or tools.

The chezmoi source directory is:

```text
~/.local/share/chezmoi
```

Use `chezmoi add <path>` for new or changed managed files, then check with:

```bash
chezmoi status
git -C ~/.local/share/chezmoi status --short
```

Use chezmoi's git wrapper for repository operations:

```bash
chezmoi git -- status --short
chezmoi git -- commit -m "<message>"
chezmoi git -- push
```

Git HTTPS authentication uses the Secret Service/libsecret credential helper:

```ini
[credential]
    helper = /usr/lib/git-core/git-credential-libsecret
```

This keeps GitHub credentials out of dotfiles. The first authenticated HTTPS
push may still need the user to provide GitHub credentials or a token
interactively; after that Git can retrieve them from the local keyring.

GNOME Keyring is the only Secret Service provider. It owns
`org.freedesktop.secrets` (D-Bus activation and the user
`gnome-keyring-daemon.socket`), and niri's portal config routes
`org.freedesktop.impl.portal.Secret` to `gnome-keyring`. The `kwallet` package
stays installed because `bitwarden`, `kio`, `skrooge`, and `qtkeychain-qt6`
depend on it, but it is disabled in the managed `~/.config/kwalletrc` with
`[Wallet] Enabled=false` so Qt/KDE apps fall back to libsecret. Do not enable
KWallet or `ksecretd` alongside GNOME Keyring. Verify with
`busctl --user status org.freedesktop.secrets` (Comm should be
`gnome-keyring-d`).

GNOME Keyring also provides the SSH agent through `gcr-ssh-agent.socket`,
enabled in the user systemd instance (the `sockets.target.wants` symlink is
managed by chezmoi). `SSH_AUTH_SOCK` is set for the whole graphical session by
`~/.config/environment.d/50-ssh-agent.conf` to `${XDG_RUNTIME_DIR}/gcr/ssh`;
do not override it from Bash startup files or start a separate `ssh-agent`.
Changes to `environment.d` reach niri and the apps it spawns only after a new
login. Verify with `echo $SSH_AUTH_SOCK` and `ssh-add -l`.

## CachyOS Package Updates and Recovery

On 2026-12-11, pacman updates failed with `no servers configured for repository`.
`/etc/pacman.conf` had been replaced with the generic Arch configuration, removing
the CachyOS repositories and disabling multilib; every server in
`/etc/pacman.d/mirrorlist` was commented out. The package database was intact.
The configuration and all four mirror lists were recovered from root snapshot
388, taken before those changes. The restored configuration retains required,
trusted package signatures for every repository, including `cachyos`.

This laptop uses the x86-64-v3 repositories. Keep these before the Arch
repositories in `/etc/pacman.conf`:

```text
cachyos-v3
cachyos-extra-v3
cachyos-core-v3
cachyos
core
extra
multilib
```

The three v3 repositories include `/etc/pacman.d/cachyos-v3-mirrorlist`;
`cachyos` includes `/etc/pacman.d/cachyos-mirrorlist`; the Arch repositories
include `/etc/pacman.d/mirrorlist`. Keep active `Server` lines in each list.
When reviewing `.pacnew` files, merge relevant changes instead of replacing
the whole configuration or ranked mirror lists with package defaults.

A checked recovery copy of `/etc/pacman.conf` and the four mirror lists is
managed by chezmoi under `~/.config/cachyos/recovery/`, with restore instructions
in its `README.md`. These are recovery references for this laptop, not files
automatically installed under `/etc` by `chezmoi apply`. Do not apply this v3
configuration to macOS or machines with a different repository/CPU setup.
Mirror rankings can change; refresh the reference only after verifying a new
configuration. The incident backups and snapshot originals remain local at
`~/.local/share/cachyos-repair/20261211/` and are not managed by chezmoi.

Verify configuration and database integrity with `pacman-conf --repo-list`,
`pacman-conf --repo core Server`, and `pacman -Dk`, then run `sudo pacman -Syu`
for the complete update. During this repair, one synchronization briefly paired
`cachyos-extra-v3.db` with an outdated signature; a subsequent synchronization
resolved it. The resulting signature was verified, and the full package update
completed. Do not disable signature checking to work around a mirror sync race.

## CachyOS Italian Locale

This laptop uses `LANG=it_IT.UTF-8` in `/etc/locale.conf`. Keep the line
`it_IT.UTF-8 UTF-8` enabled in `/etc/locale.gen` when merging package updates.
On 2026-12-18 all entries were commented out and Bash warned about
`LC_CTYPE` and `LC_COLLATE`. Re-enabling the Italian entry and running
`sudo locale-gen` restored UTF-8. Preserve any other enabled locales.

Verify with `locale -a` (look for `it_IT.utf8`) and
`LC_ALL=it_IT.UTF-8 locale charmap` (expect `UTF-8`). Keep these system files
under `/etc` and let Bash inherit the session locale.

## Codex MCP Servers

Codex MCP server configuration is managed in:

```text
~/.codex/config.toml
```

The configured `chrome-devtools` MCP server runs through:

```bash
npx -y chrome-devtools-mcp@latest
```

Serena is installed as a uv tool:

```bash
uv tool install -p 3.13 serena-agent
```

The `serena`, `serena-agent`, and `serena-hooks` commands are exposed through
`~/.local/bin`, so keep that directory in the shell `PATH`. The global Serena
configuration lives in `~/.serena/serena_config.yml`, initialised with the LSP
backend by `serena init`.

Codex connects to Serena MCP over streamable HTTP:

```text
http://127.0.0.1:9121/mcp
```

The persistent user service is:

```bash
systemctl --user status serena-mcp.service
```

It starts Serena without an initial project so it does not scan the whole home
directory at login. The Serena web dashboard is enabled and opened on service
startup. When using Serena tools in a Codex session, activate the current
repository explicitly with Serena's `activate_project` tool. The service command
is:

```bash
/home/birbante/.local/bin/serena start-mcp-server --context=codex --transport streamable-http --host 127.0.0.1 --port 9121 --enable-web-dashboard true --open-web-dashboard true
```

## Niri Config

The local niri configuration lives in `~/.config/niri`.

The active top-level config is `~/.config/niri/config.kdl`. It only includes
smaller files from `~/.config/niri/cfg/`, so most changes should be made in the
relevant file there:

- `cfg/keybinds.kdl`: active keyboard shortcuts
- `cfg/keybinds-riepilogo.txt`: user-facing shortcut help opened by `Mod+Backslash`
- `cfg/autostart.kdl`: startup processes
- `cfg/input.kdl`: input devices and keyboard settings
- `cfg/display.kdl`: outputs
- `cfg/layout.kdl`: layout, borders, shadows, and geometry
- `cfg/rules.kdl`: window rules
- `cfg/misc.kdl`: environment and miscellaneous niri settings

### Input Behavior

`focus-follows-mouse` is commented out in `~/.config/niri/cfg/input.kdl`.
Moving the pointer does not change window focus or scroll to another column;
use a click, keyboard shortcuts, or the configured mouse gestures instead.

The touchpad is configured in `~/.config/niri/cfg/input.kdl` with
`disabled-on-external-mouse`, so niri/libinput suppresses touchpad events while
an external mouse is connected. Keep this in the `touchpad` block rather than
adding a separate hotplug script.

Keyboard layouts are configured in `~/.config/niri/cfg/input.kdl` with XKB
layouts `it,us`. Use `Mod+Space` to switch between the Italian layout and the
English US layout. Caps Lock is configured as the Compose key with
`compose:caps`.

### Logitech MX Master 4

The MX Master 4 is configured through the Arch `solaar` package (1.1.20 at
setup time), which also provides the udev permissions for Logitech HID devices.
Install it with `sudo pacman -S --needed solaar` on a new Arch/CachyOS host.
Niri starts `solaar --window=hide` from `cfg/autostart.kdl`; keep one Solaar
instance running to restore settings after reconnects and process gestures.
Do not run logiops/logid alongside it.

The managed files are `~/.config/solaar/config.yaml` (device settings) and
`~/.config/solaar/rules.yaml` (Niri actions). The current device is connected
over Bluetooth, with product ID `046d:B042`. Solaar's configuration includes
its model and unit ID; another mouse or connection may need its own settings
entry. Preserve Solaar's other settings when changing the gesture mapping.

The haptic thumb panel (`Haptic`, control ID `0x01a0` / `416`) uses Solaar's
`Mouse Gestures` diversion. Click without moving toggles Niri overview. Hold,
move left/right, and release to focus the adjacent column; move up/down and
release to focus the adjacent workspace. Rules execute `niri msg action`
directly, so they also work with the minimal IntelliJ keyboard profile.
The separate `Mouse Gesture Button`, back/forward buttons, middle click,
SmartShift button, and both wheels retain their existing behavior. The current
settings retain 1000 DPI, SmartShift threshold 12, ratchet torque 75, and haptic
level 60. The horizontal wheel scrolls normally; existing `Mod+WheelScrollLeft`
and `Mod+WheelScrollRight` bindings navigate columns in the full keybind profile.

Verify with `solaar show`, the Solaar rule parser, and `niri validate`. Hardware
gesture recognition still needs a physical click/hold/move/release check; a
synthetic rule test alone does not verify physical recognition. Open `solaar`
to adjust settings in its GUI. After changing `rules.yaml`, restart Solaar to
load the rules; it must inherit the running Niri session's `NIRI_SOCKET`.

### Validation

After changing `~/.config/niri/cfg/keybinds.kdl` or any included niri
configuration file, run:

```bash
niri validate --config ~/.config/niri/config.kdl
```

If niri is running and the config validates, reload it with:

```bash
niri msg action load-config-file
```

### CachyOS GPU / NVIDIA

This host is a hybrid Intel/NVIDIA laptop. The internal eDP panel is on the
Intel DRM device, while the external HDMI output is on the NVIDIA DRM device.
The intended CachyOS-managed graphics profile is:

```text
nvidia-open-dkms.prime
intel-lpmd
intel
```

Keep CHWD as the owner of this GPU profile. Do not manually mix the profile with
the `nvidia-580xx-*`, `opencl-nvidia-580xx`, or `lib32-nvidia-580xx-*` packages;
the restored CachyOS stack uses the generic/open packages such as
`nvidia-utils`, `opencl-nvidia`, `lib32-nvidia-utils`,
`lib32-opencl-nvidia`, `linux-cachyos-nvidia-open`, and
`linux-cachyos-lts-nvidia-open`.

CHWD generates `/etc/mkinitcpio.conf.d/10-chwd.conf` with:

```text
MODULES+=(nvidia nvidia_modeset nvidia_uvm nvidia_drm)
```

It also owns the NVIDIA RTD3 workaround files under `/etc/profile.d/` and
`/usr/lib/systemd/user-environment-generators/`, and enables
`nvidia-powerd.service` plus `switcheroo-control.service`. After changing the
GPU profile or NVIDIA packages, run `mkinitcpio -P` so the CachyOS/Limine boot
entries are refreshed, then reboot. If `nvidia-smi` reports a driver/library
version mismatch before rebooting, it usually means the userspace NVIDIA package
has changed while the currently loaded kernel module is still from the previous
boot.

On 2026-12-02, Chrome fluidity was investigated while only the internal eDP
panel was active at 2560x1600, 240 Hz and scale 1.25. Chrome was already using
native Wayland and NVIDIA, and Niri was forced onto NVIDIA even though eDP is
connected to Intel. To test avoiding that cross-GPU display path, the configured
render device in `~/.config/niri/cfg/misc.kdl` was changed to Intel:

```kdl
debug {
    render-drm-device "/dev/dri/by-path/pci-0000:00:02.0-render"
}
```

Changing this option requires a full Niri session restart (logout/login); a
config reload does not switch the active rendering device. At the time of this
change, activation and the performance comparison were pending the next login;
do not treat the suspected cause or the improvement as verified.

Niri has previously rendered on Intel while presenting external HDMI through
NVIDIA, which triggered vblank warnings and stutter on the external monitor.
The previous workaround remains as a commented alternative in `misc.kdl`:
`render-drm-device "/dev/dri/by-path/pci-0000:01:00.0-render"`. If returning to
HDMI-focused use, evaluate that alternative again. Only one render-device
override should be active. Keep stable PCI by-path symlinks rather than
hardcoding `renderD*` numbers, which can change across boots. This configuration
does not switch render GPUs automatically when a monitor is connected.

### Keybind Grammar

These shortcuts were adapted from the previous Dank Linux / DMS setup. Keep the
same key grammar where possible:

- `Mod`: navigation and basic launch actions
- `Mod+Shift`: extended navigation
- `Mod+Ctrl`: movement or positional changes
- `Mod+Alt`: non-positional state, layout, or session changes

Prefer normal letters and arrow keys. Avoid layout-specific or symbol keys such
as `grave`, accented keys, comma, slash, period, minus, equal, and similar unless
there is a strong reason.

Hardware and pointer inputs such as `XF86*`, `Print`, and `WheelScroll*` are
acceptable exceptions.

### Dank / DMS Compatibility

The old backup came from Dank Linux / Dank Material Shell, but this installation
does not currently have `dms` or `kitty` installed. Do not copy old DMS commands
blindly into `~/.config/niri/cfg/keybinds.kdl`, because they may validate as
niri syntax while still doing nothing at runtime.

This host migrated to native Noctalia 5 on 2026-08-30. The installed package at
migration time was `noctalia 5.0.0_beta.10-1.1`; `qs`, `noctalia-shell`, and
their Quickshell IPC are no longer installed or used. Niri starts the shell
with:

```kdl
spawn-at-startup "noctalia"
```

Use the native Noctalia 5 IPC commands in active keybinds:

- launcher: `noctalia msg panel-toggle launcher`
- settings: `noctalia msg settings-toggle`
- system monitor: `noctalia msg panel-toggle control-center system`
- notifications: `noctalia msg panel-toggle control-center notifications`
- clipboard: `noctalia msg panel-toggle clipboard`
- lock: `noctalia msg session lock`
- power menu: `noctalia msg panel-toggle session`
- volume: `noctalia msg volume-down`, `volume-up`, and `volume-mute`
- microphone mute: `noctalia msg mic-mute`
- media: `noctalia msg media previous`, `next`, or `toggle`
- brightness: `noctalia msg brightness-down` or `brightness-up`

Noctalia 5 does not provide the old relative seek IPC. Keep seek -3/+3 seconds
on `playerctl position 3-` and `playerctl position 3+`.

Noctalia 5.0.0 beta.10 can discard an MPRIS player that registers before it has
title, artist, or album metadata, even though `playerctl` can already see it.
The symptom is `noctalia msg media ...` reporting `no active player`; restart
the player with metadata ready or restart Noctalia after playback has begun.
This is tracked upstream as `noctalia-dev/noctalia#2950`.

The old DMS-only bindings are intentionally documented as not replicated unless
DMS is installed again:

- `Mod+Alt+N`: rename workspace through DMS
- `Mod+Shift+W`: create window rule through DMS
- `Mod+Shift+N`: create a note through the Noctalia 4 clipper plugin

The old DMS full/minimal keybind file switch is recreated locally for IntelliJ
or other applications that need their own `Mod` shortcuts. `Mod+Alt+I` switches
between:

- `~/.config/niri/cfg/keybinds-full.kdl`: the complete shortcut set
- `~/.config/niri/cfg/keybinds-minimal.kdl`: only `Mod+Alt+I`,
  `Mod+Backslash`, and `Mod+Grave`

The active file included by niri remains `~/.config/niri/cfg/keybinds.kdl`.
The switch is handled by `~/.config/niri/cfg/keybind-mode`, which copies the
selected template, validates the full config, and reloads niri.
The script is Linux/Niri-specific and intentionally no-ops on macOS.

### Shortcut Help File

The visible shortcut summary lives at:

```text
~/.config/niri/cfg/keybinds-riepilogo.txt
```

It is opened by both layout aliases in `~/.config/niri/cfg/keybinds.kdl`:

```kdl
Mod+Backslash allow-inhibiting=false hotkey-overlay-title="Keybinds Summary" { spawn "alacritty" "--title" "Niri keybinds" "-e" "less" "/home/birbante/.config/niri/cfg/keybinds-riepilogo.txt"; }
Mod+Grave allow-inhibiting=false hotkey-overlay-title="Keybinds Summary (US layout)" { spawn "alacritty" "--title" "Niri keybinds" "-e" "less" "/home/birbante/.config/niri/cfg/keybinds-riepilogo.txt"; }
```

Keep `allow-inhibiting=false` on both help bindings and keep both in
`keybinds-minimal.kdl`. The configured aliases cover `Backslash` in the Italian
layout and `Grave` in the US layout. Confirm the physical keysyms in the real
Wayland session after keyboard or layout changes.

When changing key combinations in `~/.config/niri/cfg/keybinds.kdl`, update
`~/.config/niri/cfg/keybinds-full.kdl` and
`~/.config/niri/cfg/keybinds-riepilogo.txt` in the same change so the full
template and help stay in sync.

Create or refresh the help file by reading `cfg/keybinds.kdl` and grouping the
bindings by purpose. The help is a fixed-width two-column text file: first
column for key/group, second column for action/note, with a maximum of 40
characters per column and 80 characters per line. Keep the IntelliJ mode note
first, then group the main window-management sections before app/session/media
sections:

```text
Tasto / gruppo                          Azione / nota
================================================================================

Modalita IntelliJ
Linee guida
Navigazione
Spostamento / Posizione
Layout / Stato Finestra
Apps / shell
Sessione / Sistema
Audio / Media / Luminosita
Alt-Tab
Screenshot
Non replicati senza DMS
```

The help file is not generated automatically right now; it is a maintained
summary. If automation is added later, keep the generated output concise and
human-readable, and still validate niri after changing `cfg/keybinds.kdl`.

### Current Shortcut Intent

The local keymap is meant to preserve muscle memory from the previous Dank/DMS
configuration while using this system's available components:

- `Mod+A`, `Mod+S`, `Mod+M`, `Mod+N`, and `Mod+V` call native Noctalia 5
  panels.
- `Mod+T` opens `alacritty`, because `kitty` is not installed.
- `Mod+Tab` toggles niri overview.
- `Mod+Alt+I` switches between full and minimal keybind templates for IntelliJ
  keybind passthrough.
- `Mod+Backslash` on the Italian layout and `Mod+Grave` on the US layout open
  the shortcut help in both full and minimal modes.
- `Mod+Alt+Left/Right` changes column width and `Mod+Alt+J/K` changes window
  height.
- `Alt+Tab`, `Alt+Shift+Tab`, `Alt+A`, and `Alt+Shift+A` are configured through
  `recent-windows` to match the old Alt-Tab workflow.
- `Print`/`XF86Launch1` captures an area through Noctalia and Satty;
  `Ctrl+Print`/`Ctrl+XF86Launch1` captures the active screen through Noctalia
  and Satty; `Alt+Print`/`Alt+XF86Launch1` keeps Niri's native window capture.

## IntelliJ / JetBrains

IntelliJ IDEA is installed through JetBrains Toolbox:

```text
~/.local/share/JetBrains/Toolbox/apps/intellij-idea/bin/idea
```

The desktop launcher is:

```text
~/.local/share/applications/jetbrains-idea-dcb504fb-0d49-41d3-9c0a-ee02df3678b0.desktop
```

On 2026-06-13, IntelliJ started working after this package transaction:

```bash
pacman -S code docker docker-compose gimp inkscape thunderbird libreoffice-fresh libmythes skrooge scrcpy vlc virt-manager
```

The exact minimal dependency was not isolated. The likely fix came from GUI or
desktop-runtime dependencies pulled in by that transaction, especially the
Electron/desktop stack (`code`, `electron42`) or related GUI/runtime libraries
installed alongside Thunderbird, VLC, Qt, KDE Frameworks, and virt-manager.

If IntelliJ exits silently again, first run it from a terminal outside sandbox:

```bash
~/.local/share/JetBrains/Toolbox/apps/intellij-idea/bin/idea
```

Useful logs:

```text
~/.cache/JetBrains/IntelliJIdea2026.1/log/idea.log
```

If the log mentions locked cache databases or `StorageAlreadyInUseException`,
check for an already running IntelliJ process before deleting cache files.

### IntelliJ / JetBrains Limits

Large JetBrains projects need higher inotify and file descriptor limits. The
live system files are:

```text
/etc/sysctl.d/90-jetbrains-idea.conf
/etc/security/limits.d/90-jetbrains-idea.conf
/etc/systemd/user.conf.d/90-jetbrains-idea.conf
```

The configured values are:

```text
fs.inotify.max_user_watches = 1048576
fs.inotify.max_user_instances = 2048
fs.inotify.max_queued_events = 32768
DefaultLimitNOFILE = 1048576
birbante nofile = 1048576
```

Because normal chezmoi applies target the home directory, these root-owned
files are maintained by the chezmoi source script:

```text
~/.local/share/chezmoi/run_onchange_after_90-jetbrains-idea-limits.sh
```

It uses `sudo` to install the files under `/etc` and reloads the sysctl values.
Verify with:

```bash
sysctl fs.inotify.max_user_watches fs.inotify.max_user_instances fs.inotify.max_queued_events
cat /proc/$(pgrep -n -f 'intellij-idea/bin/idea')/limits | rg 'Max open files'
```

## Noctalia 5 Native Configuration

Noctalia 5 does not convert the v4 JSON/QML tree in place. Before the migration,
the complete 391-file, approximately 35 MiB v4 tree was copied and verified at:

```text
~/.local/share/noctalia-v4-backups/20260830-pre-v5-migration
```

Keep both that backup and the legacy `~/.config/noctalia` JSON/QML files intact
for rollback/reference. The active native v5 configuration is TOML:

```text
~/.config/noctalia/config.toml
```

Settings written by the v5 GUI live separately at:

```text
~/.local/state/noctalia/settings.toml
```

State values override the managed TOML. Do not delete the state file; inspect
the effective result with `noctalia config export full`. At migration time the
state file had no `[shell.screenshot]` override, so the managed screenshot
settings were effective.

### Polkit Authentication

Use the native Noctalia 5 authentication agent as the only graphical Polkit
agent in the Niri session. It is enabled in the managed configuration with:

```toml
[shell]
polkit_agent = true
```

Do not autostart a standalone Polkit agent or re-enable the legacy Noctalia 4
`polkit-agent` plugin unless intentionally replacing the native agent; running
multiple agents can cause registration conflicts. Verify the native agent with
`noctalia config export full`, the Noctalia log, and an inert authentication
request such as `pkexec /usr/bin/true`.

Validate and reload Noctalia and Niri with:

```bash
noctalia config validate ~/.config/noctalia
niri validate --config ~/.config/niri/config.kdl
noctalia msg config-reload
niri msg action load-config-file
```

The native clipboard service uses Wayland data control and is enabled by the v5
config. `wl-clipboard` remains required by Satty, and `cliphist` remains
installed, but the v4 `wl-paste --watch cliphist store` processes and `pkill
qs` restart procedure are no longer part of Noctalia startup.

### Noctalia to Satty Screenshots

Noctalia area and active-screen capture are piped to Satty. The managed files
are:

```text
~/.config/noctalia/config.toml
~/.config/satty/config.toml
```

Noctalia passes the PNG on standard input and supplies the final path through
`NOCTALIA_SCREENSHOT_PATH`. Native save/copy are disabled so cancelling Satty
does not leave an unedited image. Satty saves to `~/Immagini/Screenshot`; Enter
copies, saves, and exits, while Escape cancels and exits. `Ctrl+C` copies,
`Ctrl+S` saves to the proposed path, and `Ctrl+Shift+S` opens Save As.

The laptop mapping preserved from the pre-migration config assumes that the
physical Fn screenshot key emits `XF86Launch1`; `Print` remains an alias for
external keyboards. Confirm the emitted keysym in the real Wayland session
before treating the hardware mapping as verified, and recheck it after keyboard
or firmware changes.

### Noctalia 4 Plugins and Theme Gaps

No v4 QML plugin was copied into the native v5 plugin store. At migration time
`plugins.enabled` was empty, while the legacy tree still contained:

```text
arch-updater, calendar-widget, clipboard, clipper, daily-wallpaper,
display-settings, keybind-cheatsheet, monique, monitor-layout,
network-indicator, network-manager-vpn, niri-overview-launcher,
niri-screensaver, noctalia-calculator, noctalia-supergfxctl,
parallax-wallpaper, polkit-agent, screen-toolkit, ssh-sessions,
sys-info-widget, usb-drive-manager
```

Treat each as a separate v5 migration. Satty replaces screen capture and basic
annotation but not screen-toolkit OCR, QR, color picking, palette, pinning,
measurement, Google Lens, recording, or webcam features. The old clipper
notecard binding `Mod+Shift+N` is intentionally unassigned.

On 2026-10-20, the native v5 configuration and plugin selection were adapted
from the read-only reference host `ninetails` (`10.11.12.118`). The enabled
community plugins are:

- `oldirtty/color_picker` with the bar widget and attached panel
- `gustav0ar/drive-health` with the summary widget
- `yuuto/arch-updater` with the bar widget

Enable or repair them through `noctalia msg plugins enable <author/plugin>`;
do not copy materialized plugin code or plugin data from another host. Required
local dependencies are `hyprpicker`, `smartmontools`, and `pacman-contrib`;
`paru` supplies the optional AUR integration. Flatpak and `yay` are optional.
Drive Health's privileged full-SMART collector and Arch Updater's optional
keep-authorization Polkit rule are not installed automatically; enabling either
is a separate, explicit administrative action.

The managed TOML carries the portable bar, widget, plugin, wallpaper, Polkit,
and screenshot settings from `ninetails`. Keep hardware-specific state local:
the lockscreen remains bound to this laptop's `eDP-1`, and the remote Bluetooth
battery device path is intentionally not copied.

Native v5 materializes plugin sources, plugin data, notification history, and
other runtime state below `~/.local/state/noctalia/`; never add that tree to
chezmoi. Do not manage clipboard-derived files such as the legacy
`~/.config/noctalia/plugins/clipper/pinned.json`.

The v4 Alacritty template was not migrated to a native v5 template. On first v5
startup Noctalia removed the legacy generated
`~/.config/alacritty/themes/noctalia.toml` and its import from the live
Alacritty config; native v5 currently has no enabled template ids. On
2026-08-30 the default Noctalia 5 theme was chosen deliberately, so keep the
legacy theme and import absent in both the live configuration and chezmoi. Treat
any future native v5 Alacritty template setup as a separate, explicit change.

In chezmoi, manage the stable v5 TOML files and Niri integration explicitly.
The existing managed v4 JSON/plugin settings are legacy entries; do not refresh
them or add the full QML tree as part of v5 maintenance.

## Alacritty / Tmux

Alacritty uses `FiraCode Nerd Font Mono` so terminal glyphs can render when
needed. FiraCode Nerd Font is managed from the upstream Nerd Fonts download
page, not by storing font binaries in chezmoi. The chezmoi source script
`run_onchange_after_80-firacode-nerd-font.sh` downloads the official FiraCode
zip from `https://www.nerdfonts.com/font-downloads` /
`https://github.com/ryanoasis/nerd-fonts` and installs it under:

```text
Linux: ~/.local/share/fonts/nerd-fonts/FiraCode
macOS: ~/Library/Fonts/NerdFonts/FiraCode
```

Refresh it with `chezmoi apply` after changing the version in the script. The
script refreshes `fc-cache` on Linux when available. The Arch package
`ttf-firacode-nerd` provides the same family and can remain installed as a
system fallback.

Install `ttf-nerd-fonts-symbols` and `ttf-nerd-fonts-symbols-mono` as Nerd Font
symbol fallbacks. They provide `Symbols Nerd Font` and `Symbols Nerd Font Mono`
for glyphs that may not be covered or selected correctly by the primary terminal
font.

Starship configuration lives in `~/.config/starship.toml`. The active prompt is
an LCARS-inspired glyph-heavy multi-line prompt using the Classic palette from
TheLCARS.com: orange, moonlit-violet, blue, ice, sunglow, red, gray, and
space-white. Its structure is: exit-code header, system identity row,
dedicated `LINK` row for active IPv4 interfaces, connection row,
optional session-context rows, location/context row, optional folder-context rows,
telemetry row, and a command row that shows only the `CMD` label on success,
or a red `CMD` label on failure; `NAV`, `REPL`, or `VIS` are shown when shell
editing state needs to be visible.
The header shows the previous command's exit code as `EXIT 0` on success or
`EXIT <code>` on failure in a single-color capsule: green for success, red for
failure, padded so the first row is 80 columns long. Each primary
prompt row starts with the same full-block left rail, green after `EXIT 0` and
red after a non-zero exit. The `EXIT` header starts with an additional full
block instead of a semicircle, while the other primary rows continue with an
opening semicircle glyph, an 8-character label segment
(`SYS     `, `NODE    `, `CONN    `, `LINK    `, `LOC     `,
`GIT     `, `NODEJS  `, `PYTHON  `, `RUST    `, `GO      `, `DOCKER  `,
`CONDA   `, `KUBE    `, `KCFG    `, `CHRONO  `, or `CMD     `), a triangular
separator, and then plain foreground-only content without a background. Multiple label/value segments may
appear on the same row, as in the system identity row. The `CONN` row is
dedicated and sits after `LINK`; it shows the user plus `LOCAL` or
`SSH <client-ip>` based on `SSH_CONNECTION`, `SSH_CLIENT`, or `SSH_TTY`. The
`SYS` row shows both OS icon and OS name. Session-context rows such as
`CONDA`, `DOCKER`, `KUBE`, and `KCFG` appear immediately after `CONN` as primary
rows because they are not subordinate to the current directory; they are
generated by `~/.local/bin/starship-session-context`. Folder-context rows such
as `GIT` and project runtimes appear immediately after `LOC` only when their
Starship modules are active, indented by two plain spaces after the left rail so
they read as subordinate location context; directories without such context do
not leave blank rows. Both context helpers delegate module detection/rendering
to `starship module` and add the dynamic left rail. This
dynamic rail depends on
`STARSHIP_CMD_STATUS` being exported by `~/.bashrc.d/95-starship-prompt.sh`
before Starship is initialised by bash. The `LINK`
row is shown both locally and over SSH. The telemetry row uses a human-readable
`CHRONO YYYY-MM-DD HH:MM` segment rather than a numeric stardate.
Bright LCARS panels such as orange, yellow, aqua, blue, purple, and red should
use `color_bg_console` text; reserve `color_fg0` for genuinely dark panels such
as command duration. A timestamped backup of the original restored prompt is
kept at:

```text
~/.config/starship.toml.backup-20260707-233053
```

Avoid emoji fallback glyphs in this prompt; use only known Nerd Font private-use
symbols and test inside Alacritty and tmux after changes.

The `LINK` row is a Starship custom module backed by:

```text
~/.local/bin/starship-link-ips
```

It lists active global IPv4 addresses for physical interfaces only as
`interface=address`, for example `wlan0=10.11.12.103` when run with `--plain`.
Virtual interfaces such as Docker bridges, libvirt bridges, veth, tun/tap,
WireGuard, and macOS `utun` are intentionally hidden. For the prompt it emits
ANSI-formatted LCARS segments so each interface name becomes its own
8-character label followed by the IP address as plain foreground text. Starship
calls it through `$HOME/.local/bin/starship-link-ips` so the same config works
under Linux and macOS home directories. If no physical link is detected, the
prompt shows `NO PHYSICAL LINK` instead of leaving a blank row. Keep the script
small and shell-compatible because Starship runs it on every prompt draw. It
uses `ip` and `/sys/class/net` on Linux, and falls back to parsing `ifconfig -a`
plus `networksetup` or conservative interface-name heuristics on macOS/BSD. The
script searches `/usr/bin`, `/bin`, `/usr/sbin`, and `/sbin` explicitly because
Starship may run with a reduced `PATH` on macOS.

The prompt layout uses independent rounded capsule segments rather than one
continuous powerline chain. Keep optional modules such as git, language
runtimes, Docker, Kubernetes, command duration, and status self-contained with
their own opening and closing glyphs so disabled or inactive modules do not
leave empty separators behind.

ble.sh provides Bash autosuggestions, auto-complete while typing, and syntax
highlighting. Keep the managed local copy at `~/.local/share/blesh` on
`0.4.0-devel3-2` or newer, because the older `0.3.4` copy reparses `PS1` and
downgrades Starship's truecolor prompt escapes from 24-bit colors to indexed
ANSI colors. The chezmoi source script
`run_onchange_after_70-blesh.sh` downloads the upstream release from
`https://github.com/akinomyoga/ble.sh` and installs it there.

The Bash startup order for ble.sh is deliberate:

- `~/.bashrc.d/90-blesh.sh` sources ble.sh with `--attach=none` and sets
  `bleopt term_true_colors=semicolon` when the option exists.
- `~/.bashrc.d/95-starship-prompt.sh` initialises Starship.
- `~/.bashrc.d/99-blesh-attach.sh` runs `ble-attach` after Starship so ble.sh
  sees the final prompt and preserves the LCARS truecolor rendering.

Existing tmux panes keep already-rendered prompt text in their visible buffer.
After changing Starship symbols or terminal fonts, press Enter in old panes to
draw a fresh prompt and use `Ctrl-L` if the stale prompt remains visible.

## Bash Completion

Bash completion setup lives in `~/.bashrc.d/20-completion.sh`. Keep standard
`bash-completion` as the owner of command-specific completions such as `git`,
`paru`, and package manager commands. Load fzf key bindings for `Ctrl-r`,
`Ctrl-t`, and `Alt-c`, but do not source fzf's broad `completion.bash` by
default because it can replace command-specific completions with the generic
`_fzf_path_completion` handler.

Do not export `DOCKER_HOST` globally from Bash, Fish, or other shell startup
files. Let the Docker CLI use its default context/socket unless a project sets a
different host explicitly for that shell session.

Tmux auto-start is handled by `~/.bashrc.d/30-tmux.sh`, not by Alacritty.
Alacritty launches the normal user shell, then the shell initialisation decides
whether to enter tmux. Auto-start is disabled for local terminals: `Mod+T`
opens a normal Bash shell. Start tmux manually with `tmux` when needed.

Interactive SSH logins attach to one persistent tmux session named `ssh` with
`tmux new-session -A -s ssh`. The script only runs for interactive terminal
shells, skips when already inside tmux, and can be bypassed globally with:

```bash
NO_AUTO_TMUX=1 bash
```

For an SSH one-off bypass, use:

```bash
ssh -t <host> 'NO_SSH_TMUX=1 bash -l'
```

This keeps local terminals outside tmux while remote SSH logins return to the
same session unless explicitly bypassed.

On Linux, `30-tmux.sh` skips auto-start when the calling shell has
`NoNewPrivs=1`, and skips attaching to an existing server with that flag. This
prevents a server started inside a sandbox from disabling `sudo` in every
subsequent tmux pane, including panes opened from unrestricted Alacritty
windows. The check is a no-op on macOS. On 2026-10-26 the affected server was
found in `app-com.anthropic.Claude-7718.scope`, while Niri and Alacritty had
`NoNewPrivs=0`.

An existing process cannot clear `NoNewPrivs`; keep its sessions open until
their work is saved. New local terminals opened with `Mod+T` stay outside tmux
and can use `sudo`. After all old sessions exit, run `tmux` from an unrestricted
terminal to start a clean server. For an explicit clean terminal, launch this
through Niri:

```bash
niri msg action spawn -- alacritty -e env NO_AUTO_TMUX=1 bash
```

Running `NO_AUTO_TMUX=1 bash` inside an already restricted pane does not clear
the flag. Check it with `grep '^NoNewPrivs:' /proc/$$/status`; do not kill a
tmux server with unsaved work just to clear this condition.

The tmux configuration lives in `~/.tmux.conf`. It keeps
`default-terminal` on `tmux-256color` and enables RGB/truecolor for
`xterm-256color`, `alacritty`, and `xterm-kitty` clients. If Starship colors look
flattened or indexed again, check `tmux capture-pane -e` for `38;2`/`48;2`
escapes and reload with:

```bash
tmux source-file ~/.tmux.conf
```

Some shells may start with `TERM=xterm-kitty` even though this system does not
install the `kitty` or `kitty-terminfo` Arch packages. The ncurses database does
provide a `kitty` entry, so a local `xterm-kitty` alias is maintained at:

```text
~/.local/share/terminfo-src/xterm-kitty.terminfo
```

Chezmoi recompiles it into `~/.terminfo` through:

```text
~/.local/share/chezmoi/run_onchange_after_75-xterm-kitty-terminfo.sh
```

Verify with `infocmp xterm-kitty` and `TERM=xterm-kitty tput colors`.

## CachyOS www-data Compatibility

Ubuntu scripts on this host can use `www-data:www-data` for ownership. The
local system user and group share UID and GID 33 with Arch's `http:http`.
The account has a locked password, `/usr/bin/nologin`, and the same home path
as `http` (`/srv/http`). Both names grant the same file owner permissions.
Keep `http` first so reverse lookups such as `stat -c '%U:%G'` return
`http:http`. Compare numeric IDs in ownership checks. Avoid `userdel -r`
because the home directory is shared.

Chezmoi installs `~/.local/bin/ensure-www-data`. On a new CachyOS host, run
`sudo ~/.local/bin/ensure-www-data` to create missing entries and test
`chown www-data:www-data` on a temporary file. Running the helper without
sudo checks the existing mapping. Keep system account databases out of
chezmoi. Containers resolve account names in their own environment.

## Docker Engine Without Docker Desktop

Docker Desktop was uninstalled on 2026-12-02. Keep the system Docker Engine
(`docker.service`) and the independent `docker-compose` and `docker-buildx`
packages. Desktop previously provided those CLI plugins itself, so removing it
without installing the standalone packages would break Compose and Buildx.
The active context is `default`, using `unix:///var/run/docker.sock`; the
`desktop-linux` context and the Docker Desktop user autostart service were
removed. Do not reinstall or autostart Docker Desktop as part of routine Docker
maintenance.

The obsolete `credsStore: desktop` setting was removed from
`~/.docker/config.json`, along with the dangling Desktop CLI plugin links.
Docker CLI authentication/configuration, contexts, and their backups stay local;
do not add them to chezmoi because they can contain credentials. The pre-removal
CLI configuration, exported Desktop context, and obsolete plugin links are in:

```text
~/.local/share/docker-desktop-uninstall-backups/20261202-221244
```

Desktop's VM data at `~/.docker/desktop` (about 132 GiB at removal time) and its
GUI state at `~/.config/Docker Desktop` were retained. Desktop had 20 images and
no containers; the system Engine separately had 14 containers, 12 running, and
9 images. Uninstalling Desktop did not remove or restart those Engine containers.
Deleting the retained Desktop data requires a separate explicit request.

The Desktop-only `kubernetes.docker.internal` block was removed from
`/etc/hosts`, backed up as `/etc/hosts.pre-docker-desktop-uninstall-20261202-221244`.
The dangling `/usr/local/bin/compose-bridge` symlink was also removed.
Verify with `docker context ls`, `docker info`, `docker compose version`,
`docker buildx ls`, and `systemctl is-active docker.service`.

### Docker and WireGuard route overlap

On 2026-12-28 the conflicting Compose bridge was recreated on
`10.200.0.0/24` with gateway `10.200.0.1`. The VPN now handles the full
`172.18.0.0/16` prefix and the temporary host route was removed.
Keep VPN profiles local. Verify with `ip route show root 172.18.0.0/16`,
`ip route get "$ip"` and ordinary HTTPS while connected.

Docker Engine on this Linux host uses `/etc/docker/daemon.json` with
`default-address-pools` set to base `10.200.0.0/16`, size 24. New automatic
bridge allocations use /24 subnets. The default bridge moved to 10.200.1.0/24
at restart. Existing user-defined networks keep their subnets. Compose can
receive a different /24 after network recreation. Preserve named volumes.

Chezmoi stores a reference in `~/.config/docker-engine/address-pools.json`.
Merge the pool setting into the daemon configuration, preserving other keys,
and validate with `dockerd --validate --config-file /etc/docker/daemon.json`.
Before restarting Docker, coordinate downtime and check for ongoing jobs,
including migrations and rollbacks inside running containers. Record active
containers and restart those without automatic restart policies. Verify with
`docker info --format '{{json .DefaultAddressPools}}'` and a temporary network.

## Libvirt Windows VM / Docker Networking

The Windows 11 libvirt VM is defined in the system libvirt instance, not the
user session:

```bash
virsh -c qemu:///system list --all
```

Current network layout:

```text
VM:        win11
Network:   default
Mode:      libvirt NAT
Bridge:    virbr0
Host IP:   192.168.122.1/24
DHCP:      192.168.122.2 - 192.168.122.254
VM IP:     192.168.122.100/24
Hostname:  JeegRobot
MAC:       52:54:00:dd:99:94
Model:     virtio
```

`win11` has a persistent DHCP reservation in the libvirt `default` network:

```xml
<host mac='52:54:00:dd:99:94' name='JeegRobot' ip='192.168.122.100'/>
```

If the VM still has an old lease such as `192.168.122.200`, renew DHCP inside
Windows or reboot the VM. The reservation is applied by libvirt when the guest
requests a new lease.

For RDP from the host, connect to:

```text
192.168.122.100:3389
```

RDP must still be enabled inside Windows and allowed by the Windows firewall.
Because the VM uses libvirt NAT, `192.168.122.100` is directly reachable from
the host, but not automatically from other devices on the Wi-Fi LAN.

### Windows VM CPU Limit

`win11` keeps 2 vCPUs visible to Windows, but libvirt limits the VM to about 1
CPU core total with:

```xml
<cputune>
  <global_period>100000</global_period>
  <global_quota>100000</global_quota>
</cputune>
```

This was applied live and persistently with:

```bash
virsh -c qemu:///system schedinfo win11 --set global_period=100000 --set global_quota=100000 --live --config
```

Use `global_quota=-1` to remove the limit, or set a higher quota to allow more
CPU time. With `global_period=100000`, `global_quota=100000` means roughly 1 CPU
core total, regardless of the number of vCPUs exposed to the guest.

From Windows, host services exposed on the libvirt NAT address should be reached
through `192.168.122.1`, for example `http://192.168.122.1:21090`.

Docker publishes the local development services on the host, including ports
`21080`, `21090`, and `21091`. If Windows can ping `192.168.122.1` but cannot
open those ports, check UFW first. A UFW forward rule for `192.168.122.0/24` is
not enough for this case, because the VM is connecting directly to the host, so
the traffic hits the input chain on `virbr0`.

Allow only the libvirt NAT subnet to reach those development ports:

```bash
sudo ufw allow in on virbr0 from 192.168.122.0/24 to 192.168.122.1 port 21080 proto tcp
sudo ufw allow in on virbr0 from 192.168.122.0/24 to 192.168.122.1 port 21090 proto tcp
sudo ufw allow in on virbr0 from 192.168.122.0/24 to 192.168.122.1 port 21091 proto tcp
```

Useful checks:

```bash
virsh -c qemu:///system domiflist win11
virsh -c qemu:///system net-dhcp-leases default
virsh -c qemu:///system net-dumpxml default
virsh -c qemu:///system schedinfo win11
ss -ltnp
curl -I http://192.168.122.1:21090
journalctl -b --no-pager | rg 'UFW BLOCK|192\.168\.122|21090|21091|21080|3389'
```
