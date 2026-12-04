# Christmas Dream — PS4 Theme

A clean-room project for a custom PS4 dynamic theme, maintained in this repository.

## Build target
- Console: PS4 / PS4 Pro
- Package: installable theme PKG (category `ac`)
- Build host: GitHub Actions (Windows)
- Output artifact: `Christmas_Dream_PS4.pkg`

## Project layout
- `design/theme-spec.md` — visual and behavior specification
- `assets/source/` — editable source artwork
- `scripts/` — deterministic asset/package preparation
- `package/` — generated package input (created by the workflow)

## Current state
This is a fresh project scaffold. It does not contain the previous ZIP payload and does not claim that a PKG has been built. The next implementation stage is to add PS4 theme metadata and package-generation inputs, then validate the resulting PKG in CI.
