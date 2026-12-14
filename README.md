# Troodon-2-Klipper

This repository holds the Klipper configuration for a Troodon 2.0 printer.
The printer runs Klipper, Moonraker, Mainsail and KlipperScreen on a Raspberry Pi.
The configuration sends print notifications to a Matrix room.
The stock Troodon 2.0 Klipper package comes from the YGK3D project.
See the YGK3D video walkthrough: https://www.youtube.com/watch?v=Mjz8hzR5_DE.
If this config helps you, support YGK3D: https://www.patreon.com/user?u=80746241.

## Files

| File | Use |
|---|---|
| `printer.cfg` | Live Klipper configuration. |
| `moonraker.conf` | Live Moonraker configuration. |
| `KAMP_Settings.cfg` | KAMP tuning. KAMP is a git checkout on the host. |
| `KlipperScreen.conf` | Panel screen settings. |
| `crowsnest.conf` | Camera settings. |
| `PIS.cfg` | Toolboard MCU and the accelerometer. |
| `scripts/troodon-notify-matrix.sh` | Sends the colour-change message. |
| `scripts/troodon-print-watch.py` | Watches the print state. |
| `scripts/troodon-print-watch.service` | Systemd unit for the watcher. |
| `firmware.bin` | Stock Troodon 2.0 firmware from YGK3D. |
| `Troodon2-Klipper-YGK3D-v1_2-printer.cfg` | Stock YGK3D reference configuration. |
| `EXP1-Connections.JPG`, `EXP2-Connections.JPG`, `ADXL345-Connections.JPG` | Wiring photos from YGK3D. |

## Install

1. Put `firmware.bin` on a FAT32 SD card.
2. Power off the printer. Open the bottom. Replace the SD card on the motherboard.
3. Power on the printer. The firmware flashes once.
4. Connect the printer to the Pi with USB.
5. Copy the `.cfg` files to `~/printer_data/config` on the host.
6. Copy the `scripts/` files to `~/scripts` on the host.
7. Run `ls /dev/serial/by-id/` on the host.
8. Set the `serial:` lines in `printer.cfg` and `PIS.cfg` to your IDs.
9. Restart Klipper: `sudo systemctl restart klipper`.

NOTE: Klipper stores saved values in the `#*#` region at the end of `printer.cfg`. Keep that region last. A restart halts the printer if config sections follow the region.

CAUTION: The Z offset in `printer.cfg` was set on one machine. Determine your own Z offset before the first print. Follow https://docs.vorondesign.com/community/howto/120decibell/z_endstop_configuration.html.

## Slicer

Set this start code in the machine settings:

```text
PRINT_START EXTRUDER_TEMP=[first_layer_temperature] BED_TEMP=[first_layer_bed_temperature] AREA_START={first_layer_print_min[0]},{first_layer_print_min[1]} AREA_END={first_layer_print_max[0]},{first_layer_print_max[1]}
```

Set this end code:

```text
PRINT_END
```

## Notifications

The printer sends two message types to a Matrix room on a homeserver.
The messages reach the phone through the normal Matrix push.

Colour change:

1. The slicer inserts `M600` at the layer you choose.
2. The `M600` macro parks the toolhead. It runs `scripts/troodon-notify-matrix.sh`.
3. The script sends the message. It adds the file name of the active print.

Print end:

1. `scripts/troodon-print-watch.py` polls Moonraker every 5 seconds.
2. The print ends. The state becomes `complete`, `cancelled` or `error`.
3. The watcher runs the notify script. The script sends the message.
4. The unit `troodon-print-watch.service` starts the watcher at boot. Install it:

```bash
sudo cp ~/scripts/troodon-print-watch.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now troodon-print-watch.service
```

Test path: send `TEST_COLORCHANGE_NOTIFY` in the console. The printer sends a test message. The toolhead does not move.

NOTE: The access token is not in this repository. Two files hold it on the host:

- `~/.config/troodon-notify/config`: homeserver, room and token, for the script.
- `~/printer_data/moonraker.secrets`: Moonraker secrets file, for Apprise.

NOTE: `moonraker.conf` holds a commented `[notifier]` section. Apprise 1.13 cannot send to the homeserver used here (Tuwunel). The handshake fails with 403 and then 400. The watcher sends the print-end message instead. Remove the comment marks to try Apprise again after a fix.

## Input shaping

The accelerometer sits on the toolboard. See `PIS.cfg`.

1. Run `TEST_RESONANCES AXIS=X` in the console.
2. Run `TEST_RESONANCES AXIS=Y` in the console.
3. Set the shaper values in `[input_shaper]` in `printer.cfg`.
4. Restart Klipper.

## License

This repository uses the MIT license. See `LICENSE`.
The files `firmware.bin`, the wiring photos and `Troodon2-Klipper-YGK3D-v1_2-printer.cfg` come from the YGK3D project. They keep their upstream license.
