# Raynux brand colors

`tools/build-assets.sh` reads the `key: #RRGGBB` lines below. Change a value,
run `make assets`, and commit the regenerated files.

The default values were sampled from the supplied `wallpapers/Wallpaper.webp`
(sea and sky tones). No separate brand guide was supplied.

- accent: #38758C
- accent-light: #73A9BE
- deep: #17404F
- mist: #B4CFD9
- text-on-dark: #FFFFFF

Where they are used:

| Key            | Used for                                                      |
|----------------|---------------------------------------------------------------|
| `accent`       | Plasma accent / selection color, Calamares sidebar highlight  |
| `accent-light` | Selection alternate color, placeholder wallpaper gradients    |
| `deep`         | Calamares sidebar, SDDM fallback background, gradients        |
| `mist`         | Calamares sidebar text (inactive), gradients                  |
| `text-on-dark` | Text on `deep` / `accent` backgrounds                         |
