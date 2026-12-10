# OmaSajda

Islamic prayer times for the Omarchy bar. The bar shows the current prayer and adds the next prayer with a countdown when it is less than 30 minutes away. Between prayer windows, the bar shows the next prayer. Choose Full names, Short names, or Icons under Settings → Bar display. Click the widget for exact times and today's or tomorrow's timetable. The timetable is calculated offline.

![OmaSajda showing a timetable in its Omarchy popover](preview.png)

## Install

OmaSajda needs Node.js 18 or later and curl for city search or automatic location. Run `node --version` first to let Omarchy set up Node if needed.

```sh
omarchy plugin add https://github.com/alimkhann/omasajda.git --enable
```

Click the widget and choose your city. Use Left and Right to switch days, Down then Enter to open Settings, Tab to move between controls, and Esc to go back or close the popover. Past rows dim as their times pass. The countdown tracks the five daily prayers.

Use **Settings → Display** to choose 12- or 24-hour times and choose a short, long, system, ISO, or Hijri date. The Hijri option shows the daytime date for each timetable using Umm al-Qura. Local moon-sighting dates can differ.

## Extra prayers and solar cautions

Select the grid icon below the timetable to show the **Extras** tabs. Press Up then Enter to toggle Extras from the keyboard, then Tab to reach the tabs. Hover over a tab for the name, meaning, and time. Expand a tab for its English guide and use **+** to add the entry to the timetable. Pinned entries stay in the timetable when Extras is closed. Open a pinned row and press **−** to remove it.

Under **Settings → Extras and cautions**, choose shared Sunni guidance, Hanafi, Maliki, Shafi‘i, Hanbali, or Twelver Ja‘fari following Sistani. The setting controls the extras and solar cautions. Choose the main timetable’s calculation method separately. Overnight markers use the selected timetable’s Fajr. [Sunni solar cautions](https://dar-alifta.org/en/fatwa/details/6454/disliked-prayer-times) · [Sistani’s notes on voluntary prayer times](https://www.sistani.org/arabic/book/23/1867/)

Applicable solar cautions appear in the timetable by default, with a red countdown in the bar while one is active. The sunrise row pairs the published time with the caution window, which begins at estimated physical sunrise. The Muftiyat timetable can list an earlier Sunrise cutoff. Kazakhstan’s Muftiyat method uses the conservative end of its 40–45 minute horizon guidance, and the other methods estimate the horizon windows using solar elevation. Open a caution for guidance on unrestricted voluntary prayer and school-specific exceptions. [Muftiyat’s guide](https://namaz.muftyat.kz/kk/kniga-namaza/?article=namaz-uakyty)

Tarawih appears in Sunni Extras on Ramadan nights. The Muftiyat method uses Kazakhstan’s published dates for 2026 and 2027. Other dates use an offline calendar estimate. **Show Tarawih guide year-round** lets you open its instructions outside Ramadan. The local moon-sighting calendar can differ. Ja‘fari Extras show the individual Ramadan nawafil. [Muftiyat’s 2027 calendar](https://www.muftyat.kz/kk/holiday/dini-kunder-kestesi/2026-10-16/48888-2027-zhyildyi-dni-kunder-kestes-bektld/) · [Dar al-Ifta on Tarawih](https://www.dar-alifta.org/en/fatwa/details/24389/the-time-for-performing-the-tarawih-prayer) · [Ja‘fari Ramadan nawafil](https://academyofislam.com/wp-content/uploads/2017/05/fasting_rizvi.pdf#page=8)

## Location and calculation

Search for a city or postal code in **Settings**. The search sends your query to [Open-Meteo](https://open-meteo.com/en/docs/geocoding-api), using its GeoNames location data. Once you choose a city, subsequent timetables use the saved coordinates and time zone offline.

You can select a calculation method and either Standard or Hanafi Asr for a saved city. New Kazakhstan locations use Muftiyat with Hanafi Asr. Elsewhere the starting settings are Muslim World League and Standard Asr. Settings also offers ISNA and Karachi. The Muftiyat method uses Hanafi Asr. Local mosques can follow different conventions.

Turn on **Auto location** to estimate your city from your IP using [Omarchy's location service](https://geo.omarchy.org/). It checks when enabled and once an hour while enabled. If you turn it off or a lookup fails, the widget can use your saved city.

To set coordinates directly, pass a profile. This example saves Almaty.

```sh
omarchy bar set io.github.alimkhann.omasajda profile \
  '{"name":"Almaty","latitude":43.238293,"longitude":76.945465,"timeZone":"Asia/Almaty","method":"muftiyat","asr":"hanafi","autoLocation":false}' --json
```

## Update or remove

```sh
omarchy plugin update io.github.alimkhann.omasajda
omarchy plugin remove io.github.alimkhann.omasajda
```

## Calculation and license

The Muftiyat method uses the same PrayTimes 2.3 library and regional adjustments as the Muftiyat web timetable. The Ekibastuz calculation was checked against all 4,380 entries in the 2026 and 2027 published schedules. [Muftiyat timetable](https://www.muftyat.kz/kk/namaz_times/) · [Muftiyat API](https://namaz.muftyat.kz/ru/namaz/api/)

OmaSajda is [MIT licensed](LICENSE). The unmodified [PrayTimes.org](https://praytimes.org/) library by Hamid Zarrabi-Zadeh is included as source under [LGPL 3.0](vendor/COPYING.LESSER), with the companion [GPL 3.0 text](vendor/COPYING). The source is loaded at runtime and can be replaced independently in the plugin directory. [Vendored source from Muftiyat](https://www.muftyat.kz/static/muftyat/scripts/prayTimes.js)

Run `node --test` to check the timetable, city results, and next-prayer behavior. Tested with Omarchy 4.5 and Quickshell 0.3.2.
