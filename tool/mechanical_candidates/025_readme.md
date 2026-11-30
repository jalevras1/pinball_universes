# Batch 025 — functional illustrated ramps, matching moving flippers, compact launch grip

## Why this build exists
Android screenshots showed three provable defects: lavish cover ramps not
implemented as elevated tracks, static paddles baked into the cover plus a
second low procedural pair, and a giant center launch card and double spring
drawn over the premium machine artwork.

## New mechanics
- Two independent art-traced capture/ride/exit ramp routes per table (18 total)
  across nine current boards. Each source path is traced in its existing
  universe's 1024x1536 approved cover, mapped using the same draw transform.
- A continuous swept mouth sensor, upward approach requirement, 315 world
  units/second deterministic traversal, lower-deck collision bypass, physical
  exit velocity, per-ball cooldown and exit-only score awards.
- Every board gets developer shortcuts "LEFT IMAGE RAMP" / "RIGHT IMAGE RAMP"
  for repeatable sensor and physics testing without restarting.
- Existing Moonbridge, Citadel 3-ball vault and Brass switchyard mechanics
  remain independent and regression-tested.

## Artwork restoration and flipper physics
- Original cover PNGs and selection thumbnails remain unchanged.
- Gameplay-only 1024x1536 WebP copies have the static paddle shapes removed
  with bounded image inpainting; approved paddle pixels are isolated into
  separate RGBA PNG sprites. At rest, compositing each isolated paddle over
  its clean cover reconstructs the original cover with mean absolute pixel
  differences of ~0.01/255, verified in a local source-art check.
- Each universe has its own source-image pivot, tip, angle, paddle collider
  length, and crop bounds. Both sprite rotation and ball physics use the exact
  same dynamic pivot and rotation.
- Generic duplicate plunger spring drawing is suppressed, as the approved
  covers already include their own premium spring assemblies.
- Moonfall's thick cyan full-board ramp overlay no longer covers approved art.
- Oversized fake black/Cyan switchyard and vault plates no longer obscure the
  clockwork covers; only small functional gate/lock state indicators remain.
- Asset loads skip large unused old decorative sprites.

## UI
- Removed the large "PULL DOWN • RELEASE" center obstruction.
- The same functional drag/release plunger now has a narrow 66x137 vertical
  grip at the bottom-right next to the physical shooter tube, supporting
  separate touch identifiers from the two-thumb flipper zones.

## Remaining QA
Unit/collision/asset/bundle checks plus full GitHub release web compilation
are mandatory before updating /test/. A real Android gameplay session still
needs to verify reachability and visual quality of each ramp entrance,
flipper animation at full speed, Chrome multitouch, and the material beneath
the flippers when they are raised. Previous test build is backed up under
backup/pre-ramp-flipper-overhaul-20261130. Do not publish over stable main.
