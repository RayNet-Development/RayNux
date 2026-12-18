# Raynux convenience targets. The real builds are in tools/, debian/ and
# archiso/ (see README.md); these need a Debian trixie host or container.

.PHONY: assets wallpapers debs lint

# Regenerate branding (icons, wallpaper sizes, previews, color scheme,
# templates) from assets/. Needs python3-pil, python3-fonttools,
# fonts-inter, librsvg2-bin, optipng.
assets:
	python3 tools/build-assets.py

# Re-render the procedural extra wallpapers into assets/wallpapers-extra/,
# then package them. Needs python3-numpy as well.
wallpapers:
	python3 tools/make-extra-wallpapers.py
	python3 tools/build-assets.py

debs:
	tools/build-debs.sh

lint:
	tools/lint.sh
