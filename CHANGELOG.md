# Changelog

## 2.1.5

### Armory
- Twelve new weapons on armory pages five and six: Gravedigger's Spade, Chain Whip, Spiked Flail, Spiked Bulwark, Ogre's Cudgel, Repeating Crossbow, Serrated Halberd, Frostbound Scythe, Executioner's Greatsword, Thunder Hammer, Dragonfire Cannon and Black Knight's Lance. Each has original art, its own swing, sound, damage, reach, attack interval and finisher.
- Outfitter pieces: two armors, two shields, two permanent upgrades and two rare items. Each applies once per run and respects the chest caps.
- Weapons and pieces unlock by best round. The Field Guide armory tab now opens each item with its lore, price and unlock.
- Existing purchases, unlocks and the equipped item load unchanged. Outfit pieces use a new `shop/outfit` save key.
- Enemy-only gear moved to IDs 100–110 so it can never collide with armory slots. These IDs are never saved.

### Defeats
- Adult enemies get weapon-specific finishers: beheading with a neck fountain, crushing with bone shards and an occasional green spew, rending with entrails, frozen shatter, skewering exit sprays, charring with smoke, and a single-pulse X-ray for the Thunder Hammer. Full FX shows cut bone in severed joints.
- The 27 adult bosses finish with one of four sequences: geyser, cleave, implode or headless topple. A finale adds one soft flash and a short slow-motion beat for the remains.
- The Dreidel keeps its intact fall and adds an explosion with shock rings, sparks, smoke and gelt.
- Low FX, Off and reduced motion are respected throughout. Scout defeats are unchanged.

### Fixes
- Blackthorn patrol river and relay rounds no longer save their blood marks onto the classic arena that shares the round number. Those marks used to reappear on later maps.

### Security
- The save validator ignores quotes inside `;` comments, so a crafted comment can no longer hide deep nesting from the depth check. Saves also have a hard cap of 64 brackets; a full legitimate save uses about twenty.
- The film rebuild instructions use `mktemp -d` instead of a fixed `/tmp` path.
- `.gitignore` now covers more signing and key files, including `.p12`, `.pem`, `key.properties`, `.aab` and `.idsig`.

### Tests
- New `tests/arsenal.gd` suite for the new weapons and pieces.
- `tests/defeat.gd` renders all 250 combat profiles at FX Low and Full and checks live, impact, motion and settled frames with pixel comparisons.
- New regression tests for the Blackthorn marks fix, the save-comment bypass, outfit save round trips and 2.1.4 saves.
