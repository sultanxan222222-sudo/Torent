# Christmas Dream — visual specification

## Art direction
Premium Christmas night scene: snow-covered fairytale castle, warm golden windows, deep burgundy sky, restrained gold accents, soft snowfall. No logos, no text, no copyrighted film characters.

## PS4 theme screens
- Home screen background: 1920×1080
- Function screen background: 1920×1080
- Preview image: 740×416
- Theme icon: 512×512

## Sound and animation
The theme should use original, properly licensed audio only. Any dynamic-theme animation must be authored in the PS4-compatible format and tested on-console before being advertised as functional.

## Quality gates
1. Validate image dimensions and color formats.
2. Validate theme metadata and package category.
3. Build the PKG in CI.
4. Run package validation.
5. Install and test on PS4 Pro with GoldHEN before calling it final.
