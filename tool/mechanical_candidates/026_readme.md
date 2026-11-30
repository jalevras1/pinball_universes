# Batch 026 — mechanical launcher and real pinball scoring tasks

## Physical launcher
- Finger-driven spring pull with a 96-pixel full-charge range and a rendered
  moving chrome grip on the machine's actual lower-right shooter area.
- A smooth physical handoff at world coordinates (352,198): the ball leaves
  the vertical tube and enters the first exact waypoint of the nine independently
  authored upper return channels. Removed the previous hidden gap and snap.
- The physical elevated path and the narrow visible return rail share exactly
  the same data and source coordinates. Track material matches Celestial
  gilt/blue glass, Neon cyan steel, or Clockwork bronze/brass.
- The old 34% shifting camera launch zoom is replaced with a 3.5% stable
  anchored pulse, avoiding abrupt apparent ball jumps.

## New score tasks
- Each of the nine boards has a distinct art-matched bank of THREE physical
  breakable jewel/drop targets. Each requires two ball strikes; when broken,
  its collision disappears and the lit jewel drops out of the render.
- A complete bank of six hits lights a jackpot, gives a bank-clear bonus,
  and resets its physical targets seven seconds later.
- Shooting different targets within four seconds earns x2-x4 strike combos.
- Consecutive opposite-side ramp exits within nine seconds give a combo bonus,
  or cash in the lit jackpot. Successive collected jackpots increase in value.
- Four real bumper hits within five seconds give a bumper frenzy bonus.
- A 58%-72% precision-power plunge earns a skill shot bonus ONLY when the ball
  actually completes the visible upper return channel.
- A compact BANK / COMBO / JACKPOT indicator fits in the existing HUD.
- The developer panel has a BREAK DROP TARGET physical test shot, which
  never awards score on button press alone.

## QA / release
- Additional objective model tests cover 9 unique layouts, hit cooldowns,
  physical break/removal, combo timers, reset, multipliers, jackpot progress,
  ramp chains, precision shots, and developer-button contact.
- All existing physics and table regression tests must still pass.
- This is a separate dev candidate, never publish to root Pages.
- Backups: backup/pre-ramp-flipper-overhaul-20261130 and the current main /.
