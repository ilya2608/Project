# Echo 2nd Gen → Home Assistant voice satellite: opening, pads, 3-pin pogo jig

Applies to the **full-size Amazon Echo 2nd Gen (2017, codename `radar`, MediaTek MT8163)**,
flashed with [LibreEcho](https://github.com/aslater3/LibreEcho). Once flashed, the Echo shows up in
Home Assistant as an **ESPHome voice satellite** (voice, media, announcements, timers).

> **Check which model you have first.**
> - **Echo 2nd Gen** (tall cylinder, fabric, 3.5 mm out, round barrel power jack): this guide.
> - **Echo Dot 2nd Gen** (hockey puck, *micro-USB* port): you need **no jig and no soldering**.
>   It unlocks over its own micro-USB port. See [EchoMuse](https://github.com/wilbowes/EchoMuse)
>   (firebreak / amonet-biscuit).

## 1. Where to connect: three pads, USB only

The Echo 2nd Gen has **no external USB port**. Its USB lines come out to a **2 × 3 group of gold
contacts on the base**, under the outer cover. They're test pads on the "AMP board":

| Row | Pad | Signal | USB wire |
|---|---|---|---|
| **Outer row** (nearer the rim), end nearest the key arm | **TP13** | **GND** | black |
| Outer row, middle | **TP14** | **D−** | white |
| Outer row, far end | **TP15** | **D+** | green |
| Inner row (toward the centre) | TP17, TP19, TP22 | **do not touch** | none |

- **Do not connect 5 V.** The Echo runs from its own power adapter. Cut the red wire off and insulate it.
- **One inner-row pad reportedly carries the 15 V rail.** This jig has no holes over the inner row.
- **Don't short anything, and don't attach a UART adapter.** The installer only needs USB.
- LibreEcho took the pin order from a board photo and hasn't measured it on a device.
  **Check it with a multimeter before first use.** With the Echo unplugged, the GND pin must have
  continuity to the sleeve of the 3.5 mm audio jack.

## 2. Opening it

**With the pogo jig:** remove only the **outer cover on the base**. Nothing else comes apart.

**To solder a cable permanently instead** (LibreEcho disassembly guide, T10 + T8 Torx, tweezers):
1. T10: 4 screws on the bottom plate.
2. T10: 2 screws holding the PCB. Lift the white plate and release the ribbon cable.
3. Flip the PCB and unplug the speaker cable.
4. 4 more screws release the black plate. Remove the black side plate to reach the ribbon.
5. The speaker is **glued**: pry it up gently with a thin flat tool.
6. T8: 4 screws on the top plate. Flip up the ribbon connector latches and pull the cable.
7. Pop off the metal shield. Solder to **TP15 (D+), TP14 (D−), TP13 (GND)** on the AMP board.

Soldering only makes sense for one unit you keep. For several units, use the jig.

## 3. The jig (`echo_gen2_3pin_jig.scad`)

![top view](view_top_as_seated.png)

The **insert geometry, 3.0 mm pin pitch and key position are LibreEcho's measured, fit-tested
v6 values**. On top of that, this design adds what you need for doing many units in a row:

- **3 pins only (USB row).** The 15 V row is solid plastic and can't be reached.
- **Keyed hook.** A lip drops over the rim of the base. Turned the wrong way, the lip lands on the base
  and lifts the pins clear of the contacts.
- **Hands-free hold-down.** A tunnel takes a **20 mm velcro strap** (or a big rubber band) that wraps
  lengthwise around the whole Echo. LibreEcho says the plug *must* stay seated without being held.
- **Permanent wiring.** It has an open solder cavity, a cable channel and a **zip-tie strain-relief
  anchor**, so pulling on the cable never moves the pins.
- Engraved **D+ / D− / GND** labels and an arrow that points to the rim.

### Bill of materials
- 3 × pogo pins, **~0.66–0.68 mm barrel** (P50 class, ~16.5 mm long), rounded or crown tip
- 1 × USB-A cable (data-capable!), about 1 m, ≤ 4.2 mm diameter
- 1 × 20 mm velcro strap (~40 cm) or a large rubber band, 1 × small zip tie, 2-part epoxy or UV resin, hot glue

### Print
- **PLA or PETG**, not TPU (the key needs a stiff part). 0.4 mm nozzle, 0.2 mm layers, **no supports**.
- The STLs are already in print orientation, roof on the bed and insert pointing up.
- Start with `echo_gen2_3pin_jig_bore1p00.stl`. Use `0p90` if the pins are loose and `1p10` if they won't
  go in. LibreEcho's zip has a bore test coupon if you want to calibrate first.
- Other sizes: `openscad -D 'part="print"' -D 'pin_bore_d=1.05' -o jig.stl echo_gen2_3pin_jig.scad`

### Assemble
1. Insert the pins **from the contact face (the insert end), gold barrel end first**. They are 16 mm
   long and won't fit in from the cavity side. Push them up until the silver tips stick out **~2 mm**,
   all three at the same height. Lock the **barrels** with a tiny drop of glue at the cavity end, or rely
   on a press fit (0.90 mm bore) plus the hot glue in step 4. Keep glue off the silver plungers.
2. Feed the cable through the channel and cinch the zip tie through the anchor.
   Solder **green → D+**, **white → D−**, **black → GND** (labels on the roof). Cut and insulate red.
3. Check with a meter: no shorts between pins, and each pin reaches the right wire at the USB-A plug.
4. Fill the cavity with hot glue.
5. On the first Echo, measure that the GND pin really lands on ground (see §1).

## 4. Flashing workflow (per unit)

One-time setup on a Linux PC (Debian/Ubuntu): `sudo apt install adb fastboot e2fsprogs curl python3`.
Download the LibreEcho one-shot script and the **`amonet-radar-v1.0.0.zip`** unlock archive.
LibreEcho doesn't redistribute that archive, and its installer checks the size and SHA-256.

```bash
curl -fL -o run-one-shot.sh https://raw.githubusercontent.com/aslater3/LibreEcho/main/tools/run-one-shot.sh
chmod +x run-one-shot.sh
```

Then for each Echo:

1. Echo **unplugged from power**. Remove the base cover.
2. Seat the jig with the hook over the nearest rim, strap it down and plug the USB into the PC.
3. **Hold the Action button** (the dot button) and plug in the Echo's power adapter.
   On an already-unlocked unit, hold **Volume −** instead.
4. Check that `fastboot getvar product` reports **`RADAR`**. If it says `BISCUIT`, the unit has an old
   boot chain: run LibreEcho's `tools/radar-kaeru-migration` first.
5. Run:
   ```bash
   ./run-one-shot.sh latest --amonet-zip ~/Downloads/amonet-radar-v1.0.0.zip \
       --fastboot-serial auto --slots both --execute-hardware
   ```
   Keep the window open. The script unlocks the device, formats userdata, flashes both slots,
   reboots and opens the setup page at `http://127.0.0.1:18080/setup.html`.
   The log goes to `./libreecho-installer.log`.
6. Finish Wi-Fi setup. Then in Home Assistant go to **Settings → Devices → ESPHome** and adopt the
   satellite. Its web UI is at `http://libreecho.local:8080/`.

**Several units:** do them **one at a time** with one jig. Steps 1–3 take about a minute of handling.
LibreEcho doesn't document running several installs at once on one PC, and the `auto` serial
selection assumes a single device. If you want to try it in parallel, use one jig per Echo and pass
each unit's serial explicitly (`fastboot devices`), at your own risk.

## Caveats (from LibreEcho's own notes, as of v6 plug / radar-puffin v0.14.x)
- The pin order on the pads came from a photo, so **measure before first use**.
- LibreEcho fit-tested its v6 plug in PLA on one unit, but **hasn't yet tested a USB connection through
  the plug**. This jig uses the same insert. I couldn't test it on hardware.
- The unlock step sends an exploit payload. If it's interrupted, the unit can be soft-bricked.
  Recovery is via the BROM/amonet tooling (see LibreEcho docs and the XDA `radar` thread).
- I couldn't measure the tower and strap sizes on a real Echo. If the strap rubs on the base, reduce
  `tower_x` or `strap_w` in the `.scad`.

Sources: [LibreEcho repo](https://github.com/aslater3/LibreEcho) (install guide, Echo Gen 2 disassembly
guide, `tools/README.md`, v6 pogo plug source),
[XDA: Echo 2nd Gen (radar) unlock/root](https://xdaforums.com/t/unlock-root-twrp-unbrick-amazon-echo-2nd-gen-2017-radar.4801290/),
[HA forum: LibreEcho](https://community.home-assistant.io/t/libreecho-replacing-amazons-software-on-the-full-size-echo-gen-2-with-linux-6-1/1021372).
