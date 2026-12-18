# LevelOfCertainty

## 0.2.27-alpha

- Cache complete spell names and icons in memory by spell ID; retry incomplete lookups and clear the cache on world entry and spellbook changes.
- Removed visual spell cooldown countdowns and sweeps; icons remain fully visible, and cooldown data for upgrade recommendations is unchanged.

## 0.2.26-alpha

- Fixed native nameplate flashes during combat by suppressing both native StatusBar rendering layers without changing health values.
- Restored the original region and backdrop opacity when custom nameplates are disabled, respecting Reborn's Azerite styling.
- Removed fallback enemy markers when custom plates are disabled; chest markers are unchanged.
- Retained all existing UI features and settings. Verified in-game by the author.

## 0.2.19-alpha

- Introduced an original two-part chest arrow with a dark outline and a shaded tip. The 108 directions and all three chest colors are unchanged.
- Updated the bundled instructions for the stats layout switch and boss preview.
- Included the GPLv3 license in the download.

This build uses the same Lua files as 0.2.18-alpha.
