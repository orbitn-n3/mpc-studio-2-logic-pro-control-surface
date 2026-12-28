# MPC Studio 2 Control Surface for Logic Pro

**English** · [한국어](README.ko.md)

[![Buy me a coffee](https://img.shields.io/badge/%E2%98%95_Buy_me_a_coffee-orbitn.n3-FFDD00?labelColor=333)](https://buymeacoffee.com/orbitn.n3)

Connects the **Akai MPC Studio 2 (mk2)** to Logic Pro as a MIDI control surface: transport, tracks, volume and pan, zoom, pads with velocity, lights and the display. Logic reads the script directly; no extra app has to run.

![The MPC's display](tools/lcd_en.png)

> **This is a beta.** It has been used on one setup only: an MPC Studio 2 with Logic Pro 13.0 on macOS 26. If something is wrong on yours, please [open an issue](https://github.com/orbitn-n3/mpc-studio-2-logic-pro-control-surface/issues).

## Chop samples with the pads: OrbitChop

**[OrbitChop](https://github.com/orbitn-n3/OrbitChop)** is a free sampler made to go with this script. Play a track, hit the pads while you listen, and every hit becomes a chop. You see the waveform on the MPC's display, trim chops with the jog wheel, and use Note Repeat and 16 Level as on an MPC.

You do not need it for anything else here. Without it, only the functions marked *OrbitChop* below have nothing to control.

## Install

1. Download `MPC-Studio-2-Control-Surface-0.9.3.pkg` from [Releases](https://github.com/orbitn-n3/mpc-studio-2-logic-pro-control-surface/releases).
2. Save your project and quit Logic Pro.
3. Open the installer. It is not notarized by Apple yet, so macOS stops it: go to **System Settings > Privacy & Security**, scroll down and click **Open Anyway**.
4. Connect the MPC and open Logic Pro. **MPC Studio** appears by itself under Logic Pro > Control Surfaces > Setup.

Do not run Akai's MPC software (MPC 3, MPC Beats) at the same time, because it controls the same lights.

**By hand instead:** copy the folder `MIDI Device Scripts/Akai Professional` to `~/Music/Audio Music Apps/MIDI Device Scripts/` and restart Logic.

**Uninstall:** move `~/Music/Audio Music Apps/MIDI Device Scripts/Akai Professional/MPC Studio.device` to the Trash and restart Logic.

## Controls

| Button | Normal | With Shift |
|---|---|---|
| Play | Play | – |
| Play Start | Play from the beginning | Play from the left locator |
| Stop | Stop | Go to the beginning |
| Rec | Record | Flashback Capture |
| Overdub | Cycle | Autopunch |
| << / >> | Rewind / forward | Previous / next marker |
| < / > | Move by division | Nudge the selected region |
| Locate | Create marker | Cycle the selection |
| TC On/Off | Metronome | Count-in |
| Tap Tempo | Tap tempo | Low Latency Mode |
| Undo | Undo | Redo |
| Copy | Repeat regions | Copy |
| Erase | Delete | Delete a OrbitChop chop |
| Quantize | Quantize | Undo quantize |
| Note Repeat | OrbitChop note repeat (while held) | Logic's note repeat |
| Sample Start / End | Set left / right locator | Set punch in / out |
| Pad Mute | Mute the track | Solo the track |
| Track Select | Choose a track (hold + jog) | Record enable |
| Automation R/W | Read | Touch |
| + / − | Next / previous track | Next / previous patch |
| Program Select | Instrument window (hold + jog: pad pitch) | All plug-in windows |
| Main | Mixer | Smart Controls |
| Browse | Browser | Inspector |
| Mode | Piano Roll | Step Sequencer |
| Sample Select | OrbitChop chop mode | OrbitChop record |
| Tune | OrbitChop play/stop | Audio Track Editor |

- **Jog wheel:** moves the playhead; with Shift by division; with Track Select chooses tracks; with Zoom zooms (add Shift for vertical). Press it to zoom to fit.
- **Pads:** 1 to 16 play C1 (36) upwards, as in Drum Machine Designer. Pad Bank A to D, Full Level and 16 Level work as on an MPC.
- **Touch strip:** volume of the selected track. The Touch Strip button switches between volume, pan, send 1 and send 2.
- **Display:** the last function and its state, or OrbitChop's waveform and cuts while you use it.

To change a button, use Logic Pro > Control Surfaces > Controller Assignments, or edit the `MAP` table in `config.lua` (`keyCmd` is the number of a Logic key command, checked with Logic Pro 13.0). A new version keeps your edited file as `config.lua.previous`.

## Language

The display is in English or Korean. It follows OrbitChop if you use it, otherwise the language of your Mac when you installed the script. To fix it, set `LANGUAGE` in `config.lua` to `'en'` or `'ko'`.

## Test

```
lua tests/test.lua "MIDI Device Scripts/Akai Professional/MPC Studio.device/config.lua"
installer/build.sh          # writes the installer to dist/
```

After changing texts in the `LABEL` table, run `python3 tools/make_font.py "<path of config.lua>"`. It adds new characters to the display font and needs [D2Coding](https://github.com/naver/d2codingfont) and Pillow.

Hardware numbers: [bcrowe306/MPC-Studio-Mk2-Midi-Sysex-Charts](https://github.com/bcrowe306/MPC-Studio-Mk2-Midi-Sysex-Charts)

## Support

This is free. If it is useful to you, you can [buy me a coffee ☕](https://buymeacoffee.com/orbitn.n3).

## License

Free software under the [GNU AGPL v3](LICENSE), without any warranty. The font is listed in [THIRD_PARTY_NOTICES.txt](THIRD_PARTY_NOTICES.txt).

Not affiliated with or endorsed by Akai Professional, inMusic or Apple. Akai, MPC and Logic Pro are trademarks of their owners and are used here only to describe compatibility.
