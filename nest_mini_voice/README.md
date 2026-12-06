# Google Nest Mini → local Home Assistant voice satellite

ESPHome firmware that turns a **Google Nest Mini (2nd gen)** into a local
Home Assistant Assist satellite: on-device wake word, Home Assistant's voice
pipeline, and no Google cloud.

## Why the logic board has to be swapped

The stock Nest Mini board can't run custom firmware. It has secure boot, a
locked bootloader and signed firmware, and nobody has published a way around
that. The method that does work is the open-hardware **Onju Voice** board
([justLV/onju-voice](https://github.com/justLV/onju-voice)). It's an ESP32-S3
PCB that drops into the Nest Mini in place of the original board. You keep the
Nest Mini's shell, speaker, touch panel, mute slider and power input.

This repo has firmware for each revision of that board. See
[Which file to flash](#which-file-to-flash).

> **Only the 2nd-gen Nest Mini works** (the one with a wall-mount notch and a
> barrel-jack power plug). The 1st-gen *Google Home Mini* (micro-USB) has a
> different layout, and this board doesn't fit it.

## What the firmware does

| Feature | Details |
|---|---|
| Wake word | Runs on the device with microWakeWord: *Okay Nabu*, *Hey Jarvis* or *Hey Mycroft*, chosen from HA. No audio leaves the device until the wake word is heard. |
| Voice pipeline | Uses your HA Assist pipeline. With Whisper (or Speech-to-Phrase) and Piper it stays fully local. |
| Full duplex | The mic and speaker share one I2S bus, using native ESPHome `full_duplex`. No external components are needed. |
| Media player | HA sees the device as a `media_player`, so it can play TTS announcements, music and timers. |
| Touch panel | Left: volume down. Right: volume up. Centre: talk, stop the reply, or silence a timer. |
| Mute slider | Turns off the wake word and the mic. The LEDs show dim red while it's on. |
| LEDs | Blue twinkle = listening, blue scan = thinking, blue pulse = replying, red = error or muted, amber pulse = not connected to HA. Volume shows as a bar. |
| Timers | Supports "set a timer for 5 minutes". It rings with a chime and amber LEDs until you tap the centre. |
| Sounds | Built-in chimes in `sounds/`, so nothing is downloaded at build time. |

## Hardware build

1. **Get an Onju Voice board.** PCBWay has the shared project with turnkey
   assembly (<https://www.pcbway.com/project/shareproject/Onju_Voice_d33625a1.html>),
   so it arrives with all parts fitted. The Altium sources are in the repo's
   `hardware/` folder if you want to have it made somewhere else.
   justLV's newer [onju-v2](https://github.com/justLV/onju-v2) repo
   uses the same order link. "v2" there means new software (an OpenClaw/LLM
   server and M5 Echo support), not a different Nest Mini board.
2. **Open the Nest Mini.** Peel off the rubber base and remove the screws
   under it. Lift out the stack and unplug the speaker and the touch/LED
   flex. Then unscrew the Google board.
3. **Fit the Onju board** in the same place and reconnect the speaker and
   flex cables. With a factory-assembled board you usually won't need to
   solder anything. A soldering iron does help with small fixes, such as a
   connector that's a poor fit or a speaker lead you've reworked.
4. Close it up and power it with the original Nest Mini power supply.

## Which file to flash

The onju-v2 firmware (`onjuino/custom_boards.h`) defines three board
revisions. Pick the file for yours. The revision is printed on the PCB
silkscreen.

| Board revision | File | Notes |
|---|---|---|
| **V3** (current PCBWay board, the one onju-v2 targets) | `nest-mini-voice-v3.yaml` | Adds an "Amplifier mute" switch on GPIO21. |
| **V2** (earlier production board, original onju-voice repo) | `nest-mini-voice-v2.yaml` | Same pins, but the amplifier enable isn't wired to the ESP32. |
| V1 (prototype) | not supported | Different pinout and no PSRAM, which on-device wake word plus the media player need. |

If you're not sure, flash **V3**. On a V2 board it still works, and the
amplifier switch just does nothing.

Both board files only set pins. Everything else lives in `common/base.yaml`,
so any fix there applies to both.

### GPIO map

| Function | V3 | V2 |
|---|---|---|
| I2S LRCLK / BCLK (shared) | 13 / 18 | 13 / 18 |
| Mic data in | 17 | 17 |
| Speaker data out | 12 | 12 |
| Amp enable (MAX98357 SD) | 21 | not wired to the ESP32 |
| LEDs (6× SK6812) | 11 | 11 |
| Touch: vol up / centre / vol down | 2 / 3 / 4 | 2 / 3 / 4 |
| Mute slider | 38 | 38 |

## Flashing

1. Create `secrets.yaml` next to the YAML. Generate the API key with
   `openssl rand -base64 32`.
   ```yaml
   wifi_ssid: "YourWiFi"
   wifi_password: "..."
   nest_mini_api_key: "<32-byte base64 key>"
   nest_mini_ota_password: "..."
   ```
2. Copy your board file (`nest-mini-voice-v3.yaml` or `-v2.yaml`) into your
   ESPHome config directory, for example the ESPHome Device Builder add-on's
   `/config/esphome/`. Copy the `common/` and `sounds/` folders next to it.
3. Connect the board over USB for the first flash:
   `esphome run nest-mini-voice-v3.yaml`. You can also use **Install → Plug into
   this computer** in the Device Builder. If the board doesn't show up, hold
   BOOT while you plug it in. After that, updates go over Wi-Fi.
4. In Home Assistant, the device is found under **Settings → Devices &
   services → ESPHome**. Add it and enter the API key.
5. In **Settings → Voice assistants**, set the device's Assist pipeline. For
   a fully local setup, install the **Whisper** (or **Speech-to-Phrase**) and
   **Piper** add-ons and select them in that pipeline.

The same YAML works for several Nest Minis. `name_add_mac_suffix` gives each
one its own name.

## Tuning

- **Touch is too sensitive or doesn't respond:** set `setup_mode: true` under
  `esp32_touch` in `common/base.yaml`, flash, and watch the logs while you touch each pad. Set each
  `touch_threshold_*` substitution in your board file about halfway between the idle and touched
  readings. The raw value goes *up* when you touch on the ESP32-S3.
- **Mute slider works backwards** (dim red LEDs while the mic should be on):
  set `mute_switch_inverted: "true"` in your board file. justLV's own
  onju-v2 firmware currently skips the slider check on V3 boards, so test
  this on your unit.
- **Volume up and down are swapped:** swap `pin_touch_vol_up` and
  `pin_touch_vol_down` in your board file.
- **Wake word triggers too often or not enough:** add `probability_cutoff:`
  to a model under `micro_wake_word.models`.
- **Mic is too quiet:** raise `gain_factor` or `auto_gain` under
  `voice_assistant`.
- **Different chimes:** replace the files in `sounds/` (16 kHz mono WAV,
  FLAC or MP3), or run `sounds/generate_sounds.py <dir>` again after editing
  the tones.

## Validation status

Both board files pass `esphome config` on ESPHome **2026.11.2**, and the C++
lambdas were checked against that version's headers. I couldn't run a full
compile in my build environment because it had no access to the PlatformIO
registry, so the first compile happens on your machine. It hasn't been tested
on real hardware yet.
