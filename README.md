# Metronome for Garmin watches

A minimalist metronome for Garmin watches (Connect IQ). It gives you the beat on the screen, through vibration or with a tone, and you can combine all three. It is free and works offline.

![Screens: main, tempo slider, tap tempo, accent editor, menu](docs/screens.png)

*[Polska wersja README](README.pl.md)*

## Features

- **Three signals, freely combined.** A visual flash (a ring at the edge or the full screen), vibration and a tone.
- **Accents.** Set every beat of the bar to *Accent*, *Normal* or *Silent*. Presets: beat 1, every other beat, all, none.
  - An accent is always easy to tell apart. It gets a longer and stronger vibration, a higher tone and an orange flash.
  - *Accent adds* lets you choose which signals only the accent gets, e.g. vibration on every beat plus a tone on beat 1.
- **Tempo** from 20 to 300 BPM. Change it with UP/DOWN, the arc slider (by touch or buttons, steps of ±1 or ±10) or **tap tempo**.
  - Tap tempo stays in phase: if the metronome was running, it resumes on your taps.
- **Time signatures**: 1/4–7/4, 3/8, 5/8, 6/8, 7/8, 9/8 and 12/8.
- **Hardware-aware.** Signals the watch does not have are hidden, e.g. sound on watches without a speaker. You get a warning if vibration or tones are switched off in the watch settings.
- **Every screen type**: round AMOLED or MIP, rectangular (Venu Sq) and the 2-color Instinct and 8-color FR55 displays, which use a simplified palette.
- English and Polish.

## Timing accuracy

Each beat is scheduled in absolute time, `start + n × interval`, and a one-shot timer is re-armed for the time that remains. Timer and drawing delays therefore never add up, so the tempo does not drift.

- An adaptive correction removes the timer's constant lateness. In the simulator the average lateness was 0.1 ms with about ±5 ms jitter and zero drift.
- Vibration and tone fire before the screen redraws.
- Beats that would come too late, e.g. while the watch is busy, are skipped instead of played late.

## Controls (5-button watches, e.g. Forerunner 965)

| Button | Main screen | Tempo slider | Tap tempo | Accent editor |
|---|---|---|---|---|
| START | start / stop | step ±1 ↔ ±10 | tap | change beat level |
| UP | +1 BPM | + step | tap | previous beat |
| DOWN | −1 BPM | − step | tap | next beat |
| hold UP | menu | – | – | – |
| BACK | stop, then exit | save & back | confirm | save & back |

Touch on the main screen:

| Tap on | Opens |
|---|---|
| the BPM number | tempo slider |
| the "4/4 · Moderato" label | tap tempo |
| ≡ | menu |
| anywhere else | start / stop |

## Supported devices

131 watches with Connect IQ 3.1 or newer: Forerunner, fēnix, epix, Venu, vívoactive, Instinct, MARQ, Enduro, Descent, quatix, tactix, Approach and others. The full list is in [`manifest.xml`](manifest.xml). Edge bike computers and handheld GPS units are not included.

## Building

Requirements: the [Connect IQ SDK](https://developer.garmin.com/connect-iq/sdk/) (installed with the SDK Manager), Java 17+ and a developer key.

```bat
build.cmd
```

`build.cmd` produces two files:

- `bin\Metronom.prg`: the Forerunner 965 build. To sideload it, copy it to `GARMIN\APPS` on the watch.
- `bin\Metronom.iq`: the store package for all devices.

The script expects the key at `%USERPROFILE%\.garmin-dev\developer_key.der`. To generate one:

```bash
openssl genrsa -out developer_key.pem 4096
openssl pkcs8 -topk8 -inform PEM -outform DER -in developer_key.pem -out developer_key.der -nocrypt
```

You can also use VS Code with the *Monkey C* extension: run **Build for Device** or **Run** to start the simulator.

## Project structure

| Path | Contents |
|---|---|
| `source/Engine.mc` | timing engine, vibration and tones |
| `source/Prefs.mc` | settings, persisted and validated on load |
| `source/MainView.mc` | main screen |
| `source/TempoView.mc` | tempo slider |
| `source/TapView.mc` | tap tempo |
| `source/AccentView.mc` | accent editor |
| `source/Menus.mc` | settings menu |
| `source/Ui.mc` | shared drawing and the low-color palette |
| `resources/` | English strings and icons |
| `resources-pol/` | Polish strings |
| `monkey.jungle` | build config, including the palette per device |

## License

[MIT](LICENSE)
