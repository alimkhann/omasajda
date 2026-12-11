<h1 align="center">
  <picture>
    <source media="(prefers-reduced-motion: reduce)" srcset="docs/wordmark.png">
    <source media="(prefers-color-scheme: light) and (prefers-reduced-motion: no-preference)" srcset="docs/wordmark-shimmer-light.gif">
    <source media="(prefers-color-scheme: dark) and (prefers-reduced-motion: no-preference)" srcset="docs/wordmark-shimmer-dark.gif">
    <img src="docs/wordmark-shimmer-dark.gif" alt="OmaSajda" width="220">
  </picture>
</h1>

<p align="center"><strong>Prayer times in the Omarchy bar.</strong><br>See the next prayer at a glance. Open the bar widget for your full timetable.</p>

<p align="center">
  <a href="#install">Install</a> ·
  <a href="#use-the-bar">Timetable</a> ·
  <a href="#reminders">Reminders</a> ·
  <a href="https://github.com/alimkhann/omasajda/releases">Releases</a>
</p>

![OmaSajda's Friday timetable at its native size](preview.png)

[Prayer change in the bar](docs/screenshots/prayer-boundary.gif) · [Replay the wordmark shimmer](docs/wordmark-shimmer-dark.gif)

## Install

Install from the [Omarchy Marketplace](https://plugins.omarchy.org/plugin.html?id=io.github.alimkhann.omasajda) or use the terminal. OmaSajda needs Node.js 18 or later. City search and auto location also use curl.

```sh
omarchy plugin add https://github.com/alimkhann/omasajda.git --enable
```

Open OmaSajda and choose your city. Search uses [Open-Meteo](https://open-meteo.com/en/docs/geocoding-api). Auto location uses [Omarchy's IP lookup](https://geo.omarchy.org/). Timing and guides are available offline.

## Use the bar

- Click the upcoming prayer to switch between its time and countdown. Tomorrow's card switches every five seconds. A click pauses it for twenty seconds.
- Open **Extras** to pin a prayer to the timetable. Open **Guides** next to Extras (or press **G**) to see the guides for the current table first, followed by other prayers, cautions, and time markers.
- In **Settings**, choose your school, calculation method, bar labels, and date format. **Local observance** shows the automatic first fast and Eid dates and labels the source. You can override the dates with your community’s announcement. Mosque start times are entered separately.
- Friday shows Jumu'ah alongside Dhuhr. Sunni Extras show Tarawih during Ramadan. Ja'fari Extras show the individual Ramadan nawafil. Under **Mosque times**, enter a fixed time or your mosque’s announced offset, such as `+30` after Dhuhr for Jumu’ah or `+15` after Isha for Tarawih. The app then calculates the time for each day. It never assumes an offset.

Turn **Caution times** off in **Settings → Display** if you don’t want solar caution rows in the timetable. This doesn’t change bar warnings or reminders. Where a row has a guide, open it to read more. Settings offers shared Sunni guidance, Hanafi, Maliki, Shafi'i, Hanbali, and Twelver Ja'fari guidance following Sistani. [Sunni solar cautions](https://dar-alifta.org/en/fatwa/details/6454/disliked-prayer-times) · [Sistani on prayer times](https://www.sistani.org/english/book/26890/8501/)

## Reminders

In **Settings → Reminders**, choose the system chime, Birdsong, an adhan, or your own sound. Birdsong and Cat Purr play twice with a short pause and soft fades. With FFmpeg installed, the system chime does too. **Play** previews the full adhan. **Test** sends a sample notification. The volume reset button restores OmaSajda's volume to 100% without touching the system volume.

Use the square **Stop** button in the bar or **Stop** in the popup. Dismissing the matching reminder notification also stops its sound. Only one OmaSajda sound plays at a time.

In Adhan mode, the five daily prayers have individual recordings. Ja’fari practice uses the system chime unless you choose your own adhan. Extra prayers and mosque times always use a short system chime in this mode. Use **More options** for solar cautions, time markers, and Do Not Disturb. [Sound credits](sounds/README.md)

## A closer look

| Daily prayer guide | Reminder controls |
| :---: | :---: |
| [![The daily prayer guide, with timetable prayers listed first](docs/screenshots/guide.png)](docs/screenshots/guide.png) | [![Reminder settings with Adhan, preview, volume, and test notification controls](docs/screenshots/settings.png)](docs/screenshots/settings.png) |

## Update or remove

```sh
omarchy plugin update io.github.alimkhann.omasajda
omarchy plugin remove io.github.alimkhann.omasajda
```

Run `node --test` to check a local checkout. The [Muftiyat method](https://www.muftyat.kz/kk/namaz_times/) uses its regional adjustments and [PrayTimes 2.3](https://praytimes.org/). The Ekibastuz calculation was checked against the published 2026 and 2027 schedules.

OmaSajda is [MIT licensed](LICENSE). The vendored PrayTimes library is [LGPL 3.0](vendor/COPYING.LESSER). The wordmark uses [Mark Cuda's Omarchy Font](https://github.com/markcuda/Omarchy-Font/tree/cddbc3eaa86f982e6301c162d6ad25555411f508). [Font license](assets/omarchy-font/LICENSE)
