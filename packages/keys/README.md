# Raynux archive signing key

Put the **public** key that signs the Raynux apt and pacman repositories
here as `raynux-archive-key.asc` (ASCII-armored). Create it once with:

    tools/make-signing-key.sh

When this file exists, the package builds configure the hosted repositories:

- Debian: `raynux-common` installs `/etc/apt/sources.list.d/raynux.sources`
  and the key as `/usr/share/keyrings/raynux-archive-keyring.asc`.
- Arch: an extra `raynux-keyring` package is built, and `archiso/build.sh`
  adds it plus a `[raynux]` repository to the ISO's `/etc/pacman.conf`.

Without it, everything still builds, but installed systems get no Raynux
repository (the opt-in packages are then only available as CI artifacts).

The matching **private** key never goes in git: store it as the GitHub
Actions secret `RAYNUX_SIGNING_KEY` (see the README).
