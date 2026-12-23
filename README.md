# Twins Tale

An original 3D exploration and action game in Godot 4.7.2: open areas, ability-gated routes, shortcuts that open up, and twins who each earn their own upgrades. Characters by the Melin family.

- **Play or install:** every push to `main` tests the game, then posts `TwinsTale-Setup.exe` and a portable `TwinsTale.exe` under **Releases**, and updates the web version on the `gh-pages` branch.
- **Web version:** once, in Settings > Pages, choose "Deploy from a branch" and `gh-pages`.
- **Steam Deck:** add the portable `TwinsTale.exe` as a non-Steam game and force Proton (steps in `installer/README.txt`).

`tools/audit.py` checks the wiring without installing anything. `tests/bot.gd` plays the demo start to finish. `tools/make_assets.py` redraws faces and sounds.

## Rights

All rights reserved, including the music and sound effects, which are commercial works by Steven Melin. See `LICENSE.txt`.
