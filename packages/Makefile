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
DESTDIR  ?=
PACKAGES := common server branding desktop-kde calamares-config wallpapers-extra flatpak snap

ifeq ($(DISTRO),debian)
INITRAMFS_CFG := initramfscfg
INITRAMFS     := initramfs
else ifeq ($(DISTRO),arch)
INITRAMFS_CFG := initcpiocfg
INITRAMFS     := initcpio
else
$(error DISTRO must be debian or arch)
endif

.PHONY: all install $(addprefix install-,$(PACKAGES))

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
	@if [ "$*" = calamares-config ]; then \
	    sed -i -e 's/^  - "@INITRAMFS_CFG@"$$/  - $(INITRAMFS_CFG)/' -e 's/^  - "@INITRAMFS@"$$/  - $(INITRAMFS)/' \
	        "$(DESTDIR)/etc/calamares/settings.conf"; \
	fi
