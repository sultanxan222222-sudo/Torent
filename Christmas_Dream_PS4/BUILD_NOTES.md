# First package build

Build pipeline now creates the visual assets and a PSF metadata file under `package/`, then compiles OrbisPkgTool v1.0.0 with PS4 theme category `ac` and `IRO_TAG=2`. The workflow uploads `Christmas_Dream_PS4.pkg` only after the builder's validation succeeds.

The current first pass is a static theme. Dynamic RAF animation and audio are deliberately excluded until their format is independently validated.
