# OmaSajda

Islamic prayer times for the Omarchy bar. Click the crescent to see the next prayer, its countdown, and today's or tomorrow's timetable. OmaSajda is free and calculates times on your computer.

![OmaSajda showing the Ekibastuz timetable in its Omarchy popover](preview.png)

## Install

Run `node --version` before enabling the widget. OmaSajda needs Node.js 18 or later on the shell's PATH. The first run may set up Node on Omarchy.

Use Omarchy's plugin installer, then place OmaSajda after Weather.

```sh
omarchy plugin add https://github.com/alimkhann/omasajda.git
omarchy plugin enable io.github.alimkhann.omasajda --after omarchy.weather
```

If your bar has no Weather widget, run `omarchy plugin enable io.github.alimkhann.omasajda`.

Verified with Omarchy 4.5 and Quickshell 0.3.2. The optional location lookup uses curl.

Use Left and Right to switch days, Tab or Shift+Tab to move to a neighboring panel, Down then Enter to toggle automatic location, and Esc to close. Sunrise appears in the timetable. The countdown tracks the five daily prayers.

## Set your location

The default is Ekibastuz, Kazakhstan with the Muftiyat calculation and Hanafi Asr. Turn on **Auto location** in the popover to let Omarchy estimate your location from your public IP. It checks [Omarchy's location service](https://geo.omarchy.org/) when enabled and once an hour while enabled. VPNs and internet providers can place you in another city. Turn it off to return to your saved city.

Set another saved city by supplying its name, coordinates, and IANA time zone. This command switches the saved city to Almaty.

```sh
omarchy bar set io.github.alimkhann.omasajda profile \
  '{"name":"Almaty","latitude":43.238293,"longitude":76.945465,"timeZone":"Asia/Almaty","method":"muftiyat","asr":"hanafi"}' --json
```

Methods are `muftiyat`, `mwl` (Muslim World League), `isna`, and `karachi`. Set `asr` to `hanafi` or `standard`. The Muftiyat method uses Hanafi Asr. Auto location selects Muftiyat in Kazakhstan and Muslim World League elsewhere, with Hanafi Asr in both cases.

## Update or remove

```sh
omarchy plugin update io.github.alimkhann.omasajda
omarchy plugin remove io.github.alimkhann.omasajda
```

## Calculation and license

OmaSajda uses the same PrayTimes 2.3 library and regional minute adjustments as Muftiyat's web timetable. The Ekibastuz calculation was checked against every entry in the 2026 and 2027 published schedules. Local mosque timetables can use different conventions. [Muftiyat timetable](https://www.muftyat.kz/kk/namaz_times/) · [Muftiyat API](https://namaz.muftyat.kz/ru/namaz/api/)

OmaSajda is [MIT licensed](LICENSE). The unmodified [PrayTimes.org](https://praytimes.org/) library by Hamid Zarrabi-Zadeh is included as source under [LGPL 3.0](vendor/COPYING.LESSER), with the companion [GPL 3.0 text](vendor/COPYING). It is read at runtime and can be replaced independently in the plugin directory. [Vendored source from Muftiyat](https://www.muftyat.kz/static/muftyat/scripts/prayTimes.js)

Run `node --test` to check the timetable and next-prayer behavior.
