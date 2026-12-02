# Plainroot Blocks

Plainroot Blocks is a standalone circuit-themed falling-block puzzle for
Linux and Wayland. It runs in Godot and uses a C++ board model. From the
Plainroot Games workspace, with the sibling Plainroot API build available:

```sh
just run-blocks
just test-blocks
just stage-blocks
.stage/usr/bin/plainroot-blocks
```

Start a round with Enter or the Start button. Use Left and Right to move,
Up or X to rotate clockwise, Z to rotate counterclockwise, Down to lower
the piece, and Space to drop it. Escape pauses or resumes the round.

The 9×14 board follows the supplied artwork preview. The outline shows
where the current piece will land. A completed row plays a circuit pulse
before clearing. Clears score 100 times the number of simultaneous rows
squared. Soft and instant drops also award points, and gravity speeds up
as rows clear. The next piece appears beside the board, or above it in a
narrow window.

The game follows the active Plainroot theme through `plainroot-godot`.
It selects the light or dark board artwork to match. Locales are English,
German, Russian, Arabic, and Hebrew. Set `PLAINROOT_LOCALE` to `en`,
`de`, `ru`, `ar`, or `he` when using the launch recipe.

The bundled art is from `plainroot-blocks-assets-v5.zip`. The game imports
the manifest, 64 px board, tile, landing and pulse PNGs, and the 256 px
launcher icons. Each piece's cell and tile indices stay paired through
rotation and locking.
