# Kraken Pocket+ telemetry screen (experimental)

An optional EdgeTX telemetry-screen prototype for the RadioMaster Pocket with a 128×64 monochrome display. It is provided as a standalone extra and does not replace or modify the main Kraken Finder application.

## Install

1. Copy `KRFPOC.lua` to `/SCRIPTS/TELEMETRY/KRFPOC.lua` on the radio SD card.
2. Select the model and assign the script as a telemetry screen in the model's Telemetry setup.
3. Confirm that the model's telemetry sensors are discovered by EdgeTX.

The script name is six characters before the `.lua` extension, within the EdgeTX telemetry-script filename limit.

## Sensors

The script checks these names in order:

- Link quality: `RQly`, then `LQ`
- RSSI: `1RSS`, then `RSSI`

Sensor names depend on receiver and firmware configuration. If your radio uses different names, edit the lists near the top of `KRFPOC.lua`.

It uses EdgeTX `getSourceValue()` so a missing sensor can be distinguished from a valid zero reading, and so stale telemetry can be identified.

## Controls

- PAGE DOWN / next-page: open sensor information.
- PAGE UP / previous-page: return to the signal screen.

## Compatibility and test status

The script was reviewed against the EdgeTX 2.12 Lua API, but it has not yet been hardware-tested on a RadioMaster Pocket. Actual receiver sensor names, screen layout, and page navigation still need verification on the radio.

For initial bench checks, keep the aircraft disarmed and remove propellers. Verify that LQ and RSSI appear, that the status changes when telemetry is unavailable, and that page navigation works.

## Important limitation

This is a signal-quality display only. RSSI trend is not a direction arrow and cannot tell you where a model is located or whether you are moving toward it. It is not a substitute for the main Kraken Finder workflow.
