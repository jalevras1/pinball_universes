# Batch 027 — nine physical machine rebuilds

This batch directly addresses the observed Android defects:
- The floating PLUNGE/DRAG Flutter widget is deleted. Touch events are hit-
  tested on the actual cabinet spring visible in each approved board image.
  Two other fingers can still operate the left/right flippers independently.
  Charge pressure is measured in world coordinates instead of raw screen
  pixels, so power is consistent across phone sizes; release fires the ball.
- Each of nine machines has its own generated gameplay background AND
  corresponding selection-menu artwork, using the same high-detail approved
  celestial, neon and brass source images. Each has distinct physical
  return and passage structures engraved directly into the new cover.
- The nine elevated shooter-return tracks have the SAME precise points
  in the physics model and in the baked new artwork. No floating cyan
  return overlay; no ball disappearing in a physically disconnected handoff.
- Two independent routes per machine (18 total): real curved loops, covered
  tunnels, doorways and a quantum portal. Entrance sensors capture only
  moving balls entering in the correct direction. Each ball stays in an
  elevated or covered collision layer until release into normal gravity.
- Covered travel hides the ball beneath the machine roof and uses a tiny
  embedded locator light. Routes never instantly teleport or score without
  completion. All exits carry velocity and recapture cooldowns.
- The old instant Astral/Quantum portal repositioning code is removed and
  its legacy regression test updated to test the physical route.
- Developer diagnostics include TEST UNDERPASS and TEST LOOP / PORTAL,
  with dedicated real-physics tests for all 18 routes, their duration,
  directional entry, visible exits and non-recapture behavior.
- Existing Moonbridge, Citadel ball-lock, Brass gates, illustrated ramps
  and scoring challenges are kept; regressions must pass before publishing.

Key audit limitations:
- Nine individually modified board layouts are based on three universe
  illustrations; truly original painted art for each variant still needs a
  separate bespoke asset-production pass.
- Entrance accessibility during spontaneous gameplay, player comfort,
  Android physical touch, audio and fast multiball are pending phone tests.
- Only the `feature/solid-state-machine-layout` development branch is
  modified until CI validates code and a separate /test/ release is approved.
