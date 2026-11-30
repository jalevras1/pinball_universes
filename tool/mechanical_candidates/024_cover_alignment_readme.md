# Batch 024 — original approved artwork to separate game physics

## Source of truth

The old Flutter playfield painted nearly empty `assets/backplates/` images even
though the selected table's `assets/universe_covers/` asset contained the
approved elaborate ramps, crystals, machine housings, launch tubes and rails.
The game additionally painted unrelated procedural bumpers and metal bars
above the empty image. This caused the mismatch reported in the user's
physical Android screenshots.

This batch uses the **exact existing approved cover artwork as the visible
full-machine background** (no generated replacement), maps the complete
1024x1536 source into a consistent world-space rectangle (12,12,376,736),
and drives nine independently defined collision layouts from the same
transform. Every guide and bumper position belongs to one specific table.

The geometry catalog and exact authoring landmarks are checked into
`lib/game/approved_board_geometry.dart` and
`tool/mechanical_candidates/approved_artwork_collision_catalog.json`.
Each physical rail, bumper, and tracked reference feature is authored per
board, with different layouts for the three Celestial, three Neon, and three
Clockwork machines. The generic old variant-specific bar layouts are removed.

## Important limits — work still required before final image parity

The three universe cover illustrations remain shared as thematic visual
references among each universe's three board variants. These are NOT nine
individually approved, finished renderings. Variant-specific extra artwork,
lower flipper-pivot alignment, mechanical gate art, moonbridge routing and
actual route handoffs still require individual board proofing and adjustment.
Do NOT claim every board perfectly matches or behaves like its illustration
until a per-board phone gameplay QA is complete. This is a first working
source-art calibration pass.

## Tests and safeguards

- Unique geometry signatures and independent bumper/guide layouts for all 9.
- Exact PNG cover size and in-app asset availability.
- Source-to-world image transform equality and colliders within board bounds.
- Legacy portal & bumper tests updated to the actual Celestial art landmarks.
- The existing Moonbridge, Citadel multiball and Brass Switchyard logic is
  preserved in their respective tables pending tailored art/physics review.
- The previously verified baseline is preserved on branch
  `backup/pre-artwork-alignment-20261129`; main and published Pages remain
  unaffected until acceptance.
