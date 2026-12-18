# Raynux shared configuration packages.
#
# One source tree, two packaging front-ends:
#   debian/    -> dpkg-buildpackage  (calls: make install-<pkg> DISTRO=debian)
#   PKGBUILD   -> makepkg            (calls: make install-<pkg> DISTRO=arch)
#
# Each package directory holds:
#   files/          installed on every base
#   files-debian/   installed only on the Debian base
#   files-arch/     installed only on the Arch base
# *.in files are templates rendered by `make -C .. assets`; they are never
# installed.

DISTRO   ?= debian
# Public key of the hosted Raynux repositories (see keys/README.md).
REPO_KEY := keys/raynux-archive-key.asc
REPO_URL := https://raynet-development.github.io/RayNux
VERSION  := $(shell cat VERSION)
DESTDIR  ?=
PACKAGES := common server branding desktop-kde calamares-config wallpapers-extra flatpak snap

ifeq ($(DISTRO),debian)
INITRAMFS_CFG := initramfscfg
INITRAMFS     := initramfs
RAYNUX_NAME   := Raynux Stable
else ifeq ($(DISTRO),arch)
INITRAMFS_CFG := initcpiocfg
INITRAMFS     := initcpio
RAYNUX_NAME   := Raynux Rolling
else
$(error DISTRO must be debian or arch)
endif

.PHONY: all install install-keyring $(addprefix install-,$(PACKAGES))

all:
	@:

install: $(addprefix install-,$(PACKAGES))

$(addprefix install-,$(PACKAGES)): install-%:
	@test -n "$(DESTDIR)" || { echo "DESTDIR must be set" >&2; exit 1; }
	install -d "$(DESTDIR)"
	@for dir in $*/files $*/files-$(DISTRO); do \
	    [ -d "$$dir" ] || continue; \
	    echo "  $$dir -> $(DESTDIR)"; \
	    (cd "$$dir" && tar --exclude='*.in' --exclude='.gitkeep' -cf - .) | \
	        (cd "$(DESTDIR)" && tar --no-same-owner --no-overwrite-dir -xf -) || exit 1; \
	done
	@if [ "$*" = common ] && [ "$(DISTRO)" = debian ]; then \
	    if [ -f "$(REPO_KEY)" ]; then \
	        install -Dm644 "$(REPO_KEY)" "$(DESTDIR)/usr/share/keyrings/raynux-archive-keyring.asc"; \
	        install -d "$(DESTDIR)/etc/apt/sources.list.d"; \
	        printf '%s\n' \
	            '# Raynux packages (raynux-* and opt-ins such as raynux-flatpak).' \
	            'Types: deb' \
	            'URIs: $(REPO_URL)/apt' \
	            'Suites: trixie' \
	            'Components: main' \
	            'Signed-By: /usr/share/keyrings/raynux-archive-keyring.asc' \
	            > "$(DESTDIR)/etc/apt/sources.list.d/raynux.sources"; \
	        echo "  + Raynux apt repository ($(REPO_URL)/apt)"; \
	    else \
	        echo "  ! $(REPO_KEY) missing: raynux-common built without the Raynux apt repository"; \
	    fi; \
	fi
	@if [ "$*" = calamares-config ]; then \
	    sed -i -e 's/^  - "@INITRAMFS_CFG@"$$/  - $(INITRAMFS_CFG)/' -e 's/^  - "@INITRAMFS@"$$/  - $(INITRAMFS)/' \
	        "$(DESTDIR)/etc/calamares/settings.conf"; \
	    sed -i -e 's/@RAYNUX_NAME@/$(RAYNUX_NAME)/g' -e 's/@RAYNUX_VERSION@/$(VERSION)/g' \
	        "$(DESTDIR)/usr/share/calamares/branding/raynux/branding.desc"; \
	fi

# Arch only: pacman keyring for the hosted [raynux] repository.
install-keyring:
	@test -f "$(REPO_KEY)" || { echo "$(REPO_KEY) missing" >&2; exit 1; }
	install -Dm644 "$(REPO_KEY)" "$(DESTDIR)/usr/share/pacman/keyrings/raynux.gpg"
	gpg --with-colons --show-keys "$(REPO_KEY)" | awk -F: '/^fpr/ {print $$10 ":4:"; exit}' \
	    > "$(DESTDIR)/usr/share/pacman/keyrings/raynux-trusted"
	grep -q ':4:$$' "$(DESTDIR)/usr/share/pacman/keyrings/raynux-trusted"
	install -Dm644 /dev/null "$(DESTDIR)/usr/share/pacman/keyrings/raynux-revoked"
