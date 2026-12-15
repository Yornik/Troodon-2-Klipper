# Incident report: M600 colour change did not run

- Date: 2026-12-15
- Print: `divders_PLA_1h42m.gcode`
- Effect: The colour change at layer 11 did not run. The print completed. The letters kept the base colour.

## Timeline

1. 19:01. The slicer wrote `M600` at layer 11. The gcode was correct.
2. Before the print, the operator changed filament while the printer was idle.
3. The unload tripped the filament sensor. Klipper set the pause state.
4. The pause state was not cleared.
5. 19:24. The print started. Klipper ran the print with the stale pause state.
6. Approx. 21:17. The print reached `M600`. The macro guard read `pause_resume.is_paused` as true. The guard skipped the park, the notify, the unload and the wait.
7. The klippy log shows a reader stall of 26 seconds at that byte. It shows no second pause event.
8. The print completed. The matrix notification never fired.

## Root cause

The `M600` macro treated "already paused" as "skip everything".
A stale pause state made the macro skip the colour change without a warning.
The stale state came from a runout during an idle filament change.
Klipper starts a new SD print even when the pause state is set.

## Fix

The guard now clears a stale pause state with `RESUME_BASE`.
Then the macro always runs the full change: park, notify, unload, wait.
See `[gcode_macro M600]` in `printer.cfg`.

## Verification

1. The host received the same patch first. Backup: `printer.cfg.bak-m600-guard`.
2. Klipper restart clean. State: standby.
3. `pause_resume.is_paused` reads false.
4. The notify script sent a test message to Matrix. The message arrived.

## Lesson

When a colour change fails to fire, check the pause state first.
`gcode_shell_command` sections do not appear in `printer/objects/list`.
Test the notify path with `TEST_COLORCHANGE_NOTIFY`.
