# CachyOS repository recovery reference

Verified on 2026-12-11 for this laptop's x86-64-v3 setup. These files preserve
the configuration recovered from root snapshot 388 after pacman lost its
CachyOS repositories and all active Arch mirror servers.

- `pacman.conf` corresponds to `/etc/pacman.conf`.
- `pacman.d/` contains the Arch, CachyOS, CachyOS v3 and CachyOS v4 mirror lists.
- Package signatures remain required and trusted for every repository.
- `chezmoi apply` restores this reference directory only; it does not overwrite
  `/etc` or change the current mirror ranking.

Use only on the matching CachyOS host, after reviewing the diff and confirming
that no package manager is running. Save the current files before restoring:

```bash
recovery_backup="$HOME/.local/share/cachyos-repair/$(date +%Y%m%d-%H%M%S)"
mkdir -p "$recovery_backup/pacman.d"
cp /etc/pacman.conf "$recovery_backup/"
for mirror in mirrorlist cachyos-mirrorlist cachyos-v3-mirrorlist cachyos-v4-mirrorlist; do
    cp "/etc/pacman.d/$mirror" "$recovery_backup/pacman.d/"
done

sudo install -o root -g root -m 0644 \
    "$HOME/.config/cachyos/recovery/pacman.conf" /etc/pacman.conf
for mirror in mirrorlist cachyos-mirrorlist cachyos-v3-mirrorlist cachyos-v4-mirrorlist; do
    sudo install -o root -g root -m 0644 \
        "$HOME/.config/cachyos/recovery/pacman.d/$mirror" "/etc/pacman.d/$mirror"
done

pacman-conf --repo-list
pacman-conf --repo core Server
pacman -Dk
sudo pacman -Syu
```

Expect seven repositories: `cachyos-v3`, `cachyos-extra-v3`, `cachyos-core-v3`,
`cachyos`, `core`, `extra`, `multilib`. Mirror URLs can age; check their health
before using this reference in a future recovery. Merge `.pacnew` changes
without losing repository blocks or all active `Server` lines.

The original incident files and snapshot copies are retained locally under
`~/.local/share/cachyos-repair/20261211/`, outside chezmoi.
