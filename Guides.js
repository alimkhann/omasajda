const schools = ['common', 'hanafi', 'maliki', 'shafii', 'hanbali', 'jafari'];

const obligatory = {
  fajr: { rakats: 2, meaning: "Fajr is the obligatory dawn prayer. Its time runs from true dawn to sunrise.",
    practice: "Pray two rak'ahs. The Qur'an is usually recited aloud in both when you lead the prayer." },
  dhuhr: { rakats: 4, meaning: "Dhuhr is the midday prayer. It begins after the sun passes its highest point.",
    practice: "Pray four rak'ahs with quiet recitation. Sit for tashahhud after the second and fourth rak'ahs." },
  asr: { rakats: 4, meaning: "Asr is the afternoon prayer. It ends at sunset.",
    practice: "Pray four rak'ahs with quiet recitation. Check the Asr convention in Settings against the timetable you follow." },
  maghrib: { rakats: 3, meaning: "Maghrib is the prayer after sunset.",
    practice: "Pray three rak'ahs. Sit for tashahhud after the second and third. When leading, recite aloud in the first two." },
  isha: { rakats: 4, meaning: "Isha is the evening prayer. In Sunni timetables, it starts after twilight fades.",
    practice: "Pray four rak'ahs. When leading, recite aloud in the first two and quietly in the last two." },
};

const sources = {
  rawatibTen: ['Sahih al-Bukhari 1180', 'https://sunnah.com/bukhari:1180'],
  rawatibTwelve: ['Jami at-Tirmidhi 415', 'https://sunnah.com/tirmidhi:415'],
  asrSunnah: ['Jami at-Tirmidhi 430', 'https://sunnah.com/tirmidhi:430'],
  maghribSunnah: ['Sahih al-Bukhari 1183', 'https://sunnah.com/bukhari:1183'],
  hanafiRawatib: ['Darul Iftaa Chicago · Hanafi Sunnah prayers', 'https://daruliftaa.us/fatwa/829/'],
  hanafiRawatibVariants: ['SeekersGuidance · Hanafi Sunnah prayers', 'https://seekersguidance.org/answers/hanafi-fiqh/what-are-the-confirmed-sunna-and-non-confirmed-sunna-prayers-associated-with-the-obligatory-prayers/'],
  hanbaliRawatib: ['Ibn Muflih · Hanbali Sunnah prayers', 'https://www.islamweb.org/ar/library/content/96/489/السنن-الراتبة'],
  fridayRakats: ['Sunan an-Nasa\'i 1420', 'https://sunnah.com/nasai:1420'],
  missedFriday: ['Dar al-Ifta · Missing Friday prayer', 'https://www.dar-alifta.org/en/fatwa/details/22217/manner-of-making-up-the-missed-friday-prayer'],
  fridayArrival: ['SeekersGuidance · Arriving during the khutbah', 'https://seekersguidance.org/answers/hanafi-fiqh/friday-praying-sunnas-upon-entering-after-the-khutba-starts/'],
  hanafiFriday: ['SeekersGuidance · Hanafi Friday prayer', 'https://seekersguidance.org/answers/hanafi-fiqh/the-obligatory-sunna-prayers-for-friday/'],
  jafariFriday: ['Sistani · Friday prayer', 'https://www.sistani.org/english/book/26890/8509/'],
  daily: ['Dar al-Ifta · How to pray', 'https://www.dar-alifta.org/en/article/details/250/how-to-perform-prayer-salah'],
  solar: ['Dar al-Ifta · Prayer cautions', 'https://www.dar-alifta.org/en/fatwa/details/6454/disliked-prayer-times'],
  dawnQunut: ['Dar al-Ifta · Qunut at Fajr', 'https://www.dar-alifta.org/en/fatwa/details/7895/what-is-the-ruling-on-making-qunut-during-the-morning-prayer'],
  hanafiSunrise: ['SeekersGuidance · Fajr and sunrise', 'https://seekersguidance.org/answers/hanafi-fiqh/fajr-prayer-and-sunrise/'],
  hanafiSolar: ['SeekersGuidance · Hanafi prayer cautions', 'https://seekersguidance.org/answers/hanafi-fiqh/when-do-the-prohibited-times-to-pray-enter/'],
  shafiiSolar: ['SeekersGuidance · Shafi\'i prayer cautions', 'https://seekersguidance.org/answers/guidance-answers/in-shafii-fiqh-are-there-any-forbidden-times-for-tahiyyat-al-masjid/'],
  hanbaliSolar: ['Ibn \'Uthaymin · Prayer cautions', 'https://islamqa.info/en/answers/48998'],
  hanafiAsr: ['SeekersGuidance · Hanafi Asr time', 'https://seekersguidance.org/answers/hanafi-fiqh/the-hanafi-asr-time/'],
  shafiiAsr: ['SeekersGuidance · Shafi\'i Asr time', 'https://seekersguidance.org/answers/shafii-fiqh/can-our-masjid-delay-the-congregational-asr-prayer-to-accommodate-the-hanafis/'],
  hanafiIsha: ['SeekersGuidance · Hanafi Isha time', 'https://seekersguidance.org/answers/hanafi-fiqh/when-does-isha-time-end-and-is-it-disliked-to-pray-it-after-midnight/'],
  duha: ['Dar al-Ifta · Duha', 'https://www.dar-alifta.org/en/fatwa/details/22392/time-rak%CA%BFahs-and-qunut-in-the-individual-duha-prayer'],
  voluntary: ['Dar al-Ifta · Voluntary prayers', 'https://www.dar-alifta.org/en/article/details/1892/voluntary-prayers'],
  hanafiVoluntary: ['SeekersGuidance · Hanafi voluntary prayers', 'https://seekersguidance.org/answers/hanafi-fiqh/ishraq-chasht-awwabin-prayers/'],
  hanafiDuha: ['SeekersGuidance · Hanafi Duha', 'https://seekersguidance.org/answers/hanafi-fiqh/when-can-one-pray-salat-al-duha/'],
  malikiVoluntary: ['SeekersGuidance · Maliki voluntary prayers', 'https://seekersguidance.org/answers/maliki-fiqh/a-summary-of-the-non-obligatory-prayers-in-the-maliki-school/'],
  shafiiVoluntary: ['SeekersGuidance · Shafi\'i voluntary prayers', 'https://seekersguidance.org/answers/shafii-fiqh/order-of-sunnah-prayers-in-shafii-school/'],
  shafiiNight: ['SeekersGuidance · Shafi\'i Witr and Tahajjud', 'https://seekersguidance.org/answers/shafii-fiqh/what-are-the-rulings-on-witr-and-tahajjud-in-the-shafii-school/'],
  hanbaliDuha: ['Ibn \'Uthaymin · Ishraq and Duha', 'https://islamqa.info/en/answers/129956'],
  tahajjud: ['Jordan Iftaa · Tahajjud', 'https://www.aliftaa.jo/QuestionPrintEn.aspx?QuestionId=3498'],
  witr: ['Dar al-Ifta · Ways to pray Witr', 'https://www.dar-alifta.org/en/fatwa/details/7919/offering-the-witr-prayer-in-three-rakas-with-one-tashahud'],
  hanafiWitr: ['SeekersGuidance · Hanafi Witr', 'https://seekersguidance.org/answers/prayer/the-hadiths-on-the-witr-prayer-according-to-the-hanafi-legal-school/'],
  witrQunut: ['Dar al-Ifta · Qunut at Witr', 'https://www.dar-alifta.org/en/fatwa/details/23880/juristic-views-on-qunut-in-witr-and-fajr-prayers'],
  hanbaliWitr: ['Ibn \'Uthaymin · Witr qunut', 'https://islamqa.info/en/answers/12311'],
  tarawihTime: ['Dar al-Ifta · Tarawih timing', 'https://www.dar-alifta.org/en/fatwa/details/24389/the-time-for-performing-the-tarawih-prayer'],
  tarawihCount: ['Dar al-Ifta · Tarawih rak\'ahs', 'https://www.dar-alifta.org/en/fatwa/details/7879/what-is-the-correct-ruling-of-the-number-of-units-of-prayer-in-tarawih'],
  fasting: ['Dar al-Ifta · Start of the fast', 'https://www.dar-alifta.org/en/fatwa/details/8075/the-beginning-of-the-fasting-hours'],
  midnight: ['Islam Q&A · Islamic midnight', 'https://islamqa.info/en/answers/10125'],
  jafariDaily: ['Sistani · Times and rak\'ahs', 'https://www.sistani.org/english/book/26890/8501/'],
  jafariForm: ['Sistani · How to pray', 'https://www.sistani.org/english/book/26890/8502/'],
  jafariEvening: ['Sistani · Maghrib and Isha', 'https://www.sistani.org/english/book/48/2212/'],
  jafariNafila: ['Sistani · Voluntary rak\'ahs', 'https://www.sistani.org/english/book/48/2215/'],
  jafariNafilaTimes: ['Sistani · Voluntary prayer times', 'https://www.sistani.org/english/book/48/2216/'],
  jafariGhufayla: ['Sistani · Ghufayla recitations', 'https://www.sistani.org/english/book/48/2217/'],
  jafariNight: ['Sistani · Night prayer and midnight', 'https://www.sistani.org/english/qa/01274/'],
  jafariQunut: ['Sistani · Qunut', 'https://www.sistani.org/english/book/48/2243/'],
  jafariFasting: ['Sistani · Fasting', 'https://www.sistani.org/english/book/26890/8510/'],
  jafariRamadan: ['Sayyid Muhammad Rizvi · Ramadan nawafil', 'https://academyofislam.com/wp-content/uploads/2017/05/fasting_rizvi.pdf#page=8'],
  jafariMoon: ['Sistani · Crescent sighting', 'https://www.sistani.org/english/book/48/2297/'],
};

const dailyCompanions = {
  common: {
    fajr: "Pray two brief Sunnah rak'ahs before the obligatory Fajr.",
    dhuhr: "Pray two Sunnah rak'ahs after Dhuhr. Reports describe both two and four before it. Follow the practice of your school.",
    asr: "You can pray four voluntary rak'ahs before Asr. The regular confirmed Sunnah prayers are associated with the other daily prayers.",
    maghrib: "Pray two Sunnah rak'ahs after Maghrib.",
    isha: "Pray two Sunnah rak'ahs after Isha. Witr is a separate prayer.",
  },
  hanafi: {
    fajr: "Pray two confirmed Sunnah rak'ahs before the obligatory Fajr.",
    dhuhr: "Pray four confirmed Sunnah rak'ahs before Dhuhr as a single prayer. Sit after the second rak'ah and finish with salam after the fourth. Pray two confirmed rak'ahs after Dhuhr. You can add another voluntary pair afterward.",
    asr: "Before Asr, four rak'ahs are recommended as an unconfirmed Sunnah. You can also pray two.",
    maghrib: "Pray two confirmed Sunnah rak'ahs after Maghrib. You can pray more in pairs as Awwabin.",
    isha: "Pray two confirmed Sunnah rak'ahs after Isha. Some Hanafi teachers recommend four before Isha, and two are also an option. You can add two voluntary rak'ahs after the confirmed pair. Witr is separate.",
  },
  maliki: {
    fajr: "Pray two rak'ahs before the obligatory Fajr. Malikis call this prayer raghiba, a special recommendation for these two rak'ahs.",
    dhuhr: "Nafilah before and after Dhuhr is strongly recommended. Four rak'ahs before and four after are preferred. End each pair with salam.",
    asr: "Nafilah before Asr is strongly recommended. Four rak'ahs in two pairs are preferred.",
    maghrib: "Two rak'ahs of nafilah after Maghrib are strongly recommended. Six in pairs are preferred.",
    isha: "After Isha, pray two strongly recommended rak'ahs of Shaf'. End that pair with salam, then pray the single rak'ah of Witr, a confirmed Sunnah.",
  },
  shafii: {
    fajr: "Pray two brief confirmed Sunnah rak'ahs before the obligatory Fajr.",
    dhuhr: "Pray two confirmed Sunnah rak'ahs before Dhuhr and two after. You can add another pair on each side.",
    asr: "Before Asr, you can pray four rak'ahs in pairs as an unconfirmed Sunnah.",
    maghrib: "Pray two confirmed Sunnah rak'ahs after Maghrib. You can also pray two brief rak'ahs before it if there is time before the iqamah.",
    isha: "Pray two confirmed Sunnah rak'ahs after Isha. You can also pray two brief rak'ahs before it if there is time before the iqamah. Witr is separate.",
  },
  hanbali: {
    fajr: "Pray two brief confirmed Sunnah rak'ahs before the obligatory Fajr. These are the most emphasized of the regular Sunnah prayers in the Hanbali school.",
    dhuhr: "The standard Hanbali list has two confirmed Sunnah rak'ahs before Dhuhr and two after. You can also pray four before Dhuhr, as reported in another narration.",
    asr: "You can pray four voluntary rak'ahs before Asr. They fall outside the standard Hanbali list of confirmed daily Sunnah prayers.",
    maghrib: "Pray two confirmed Sunnah rak'ahs after Maghrib. You can also pray two voluntary rak'ahs after the call and before the congregation starts.",
    isha: "Pray two confirmed Sunnah rak'ahs after Isha. Witr is a separate prayer.",
  },
  jafari: {
    fajr: "Pray two rak'ahs of nafilah before the obligatory Fajr. If the sky in the east has begun to redden, give the obligatory prayer priority.",
    dhuhr: "Pray eight rak'ahs of nafilah before Dhuhr, in four pairs. On Fridays, four extra rak'ahs are recommended across the Dhuhr and Asr nawafil. Leave out this nafilah when travel requires you to shorten Dhuhr.",
    asr: "Pray eight rak'ahs of nafilah before Asr, in four pairs after Dhuhr. The Friday nawafil have their own timing. Leave out this nafilah when travel requires you to shorten Asr.",
    maghrib: "Pray four rak'ahs of nafilah after Maghrib, in two pairs. If the western twilight has faded, give Isha priority.",
    isha: "Pray two seated rak'ahs of nafilah after Isha. Sistani counts the pair as one rak'ah in the daily total. When traveling, you may offer the pair with the intention of raja', which means hoping Allah desires the act.",
  },
};

const dailyCompanionReferences = {
  common: {
    dhuhr: ['rawatibTen', 'rawatibTwelve'],
    asr: ['asrSunnah', 'rawatibTen'],
    standard: ['rawatibTen'],
  },
  hanafi: { standard: ['hanafiRawatib', 'hanafiRawatibVariants'] },
  maliki: { standard: ['malikiVoluntary'] },
  shafii: { standard: ['shafiiVoluntary'] },
  hanbali: {
    dhuhr: ['hanbaliRawatib', 'rawatibTwelve'],
    asr: ['hanbaliRawatib', 'asrSunnah'],
    maghrib: ['hanbaliRawatib', 'maghribSunnah'],
    standard: ['hanbaliRawatib'],
  },
  jafari: { standard: ['jafariNafila', 'jafariNafilaTimes'] },
};

const supplementary = {
  jummah: {
    rakats: 2,
    meaning: "Jumu'ah is the Friday congregational prayer. A valid Jumu'ah takes the place of that day's Dhuhr.",
    practice: "Check your mosque's time. Listen to the khutbah, then pray two rak'ahs behind the imam. If you are excused or miss the prayer, pray Dhuhr as usual.",
    references: ['fridayRakats', 'missedFriday'],
  },
  ishraq: {
    meaning: "Ishraq is a voluntary prayer early in the morning, once the sun has risen clear of the horizon.",
    practice: "Wait until the sunrise caution ends, then pray two rak'ahs as you would any two-rak'ah voluntary prayer. Many scholars count it as Duha prayed early.",
    references: ['duha'],
  },
  duha: {
    meaning: "Duha is the voluntary midmorning prayer. Its window opens once the sun has risen sufficiently and ends before it reaches its highest point.",
    practice: "Start with two rak'ahs and end with salam. If you want to pray more, add another pair.",
    references: ['duha'],
  },
  awwabin: {
    meaning: "Awwabin here means the voluntary prayers some Sunni communities pray after Maghrib. The name means those who keep turning back to Allah.",
    practice: "After praying Maghrib, offer two voluntary rak'ahs at a time before Isha.",
    references: ['voluntary'],
  },
  tahajjud: {
    meaning: "Tahajjud is the night prayer you get up to pray after sleeping. The timetable shows the start of the last third of the night.",
    practice: "After Isha, sleep for a while, then get up before Fajr. Start with two rak'ahs. End each pair with salam. If you have still to pray Witr, you can finish with it.",
    references: ['tahajjud'],
  },
  witr: {
    meaning: "Witr means odd. It closes the voluntary prayers of the night with an odd number of rak'ahs.",
    practice: "Pray after Isha and before true dawn. One common form is to pray two rak'ahs, end with salam, then pray one on its own. Choose a school in Settings to see its form.",
    references: ['witr'],
  },
  tarawih: {
    meaning: "Tarawih is the Sunni night prayer in Ramadan. The name refers to the rests people take between sets of rak'ahs.",
    practice: "Pray after Isha and before Witr. Pray in pairs and say salam after each pair. If you join a congregation, follow your imam.",
    references: ['tarawihTime', 'tarawihCount'],
  },
  maghribNafila: {
    meaning: "These are the regular recommended rak'ahs after the obligatory Maghrib prayer.",
    practice: "After Maghrib, pray two pairs of two rak'ahs, ending each pair with salam. If you wait until the redness in the west has faded, give Isha priority.",
    references: ['jafariNafila', 'jafariNafilaTimes'],
  },
  ghufayla: {
    meaning: "Ghufayla is a recommended two-rak'ah prayer between Maghrib and Isha. Its name refers to a short time of heedlessness.",
    practice: "Pray it between Maghrib and Isha. After al-Fatihah, recite Qur'an 21:87 and 21:88 in the first rak'ah and 6:59 in the second. Say the Ghufayla supplication before bowing in the second rak'ah. Ask for what you need in the middle of that supplication.",
    recitation: "Allahumma inni as'aluka bi-mafatihil-ghaybi allati la ya'lamuha illa anta, an tusalliya 'ala Muhammadin wa ali Muhammad, wa an taf'ala bi ...\n\nAsk for what you need here. Then continue.\n\nAllahumma anta waliyyu ni'mati wal-qadiru 'ala talabati. Ta'lamu hajati fa-as'aluka bi-haqqi Muhammadin wa ali Muhammad, 'alayhi wa 'alayhimus-salam, lamma qadaytaha li.",
    references: ['jafariGhufayla'],
  },
  ishaNafila: {
    meaning: "This is the recommended prayer after Isha. It is also called Wutayra.",
    practice: "Pray two rak'ahs sitting down. It is best to pray them just after Isha, and the time lasts until Islamic midnight.",
    references: ['jafariNafila', 'jafariNafilaTimes'],
  },
  layl: {
    meaning: "Salat al-Layl is the recommended night prayer. Praying near Fajr is preferable. You may also pray it earlier in the night.",
    practice: "Pray eight rak'ahs in pairs, then two for Shaf' and one for Witr. If time is short, you can pray Shaf' and Witr, or just Witr.",
    references: ['jafariNafilaTimes', 'jafariNight'],
  },
  jafariWitr: {
    meaning: "Witr is the single rak'ah at the end of Salat al-Layl. You can also pray it on its own.",
    practice: "Pray one rak'ah. Before bowing, it is recommended to raise your hands for qunut and ask Allah for forgiveness or anything else you need. Then bow and finish the prayer as usual.",
    references: ['jafariNight', 'jafariQunut'],
  },
  ramadanNafila: {
    meaning: "These are extra voluntary prayers Ja'fari Muslims can pray on Ramadan nights.",
    practice: "Pray on your own, two rak'ahs at a time. One common schedule recommends 20 on each of the first 20 nights and 30 on later nights. There is a separate recommendation of 100 on each of the 19th, 21st and 23rd nights. Follow the Ramadan dates set by the moon-sighting authority you trust.",
    references: ['jafariRamadan', 'jafariMoon'],
  },
  imsak: {
    kind: 'marker',
    meaning: "Imsak means holding back. This reminder comes a little before true dawn.",
    practice: "Use it as a reminder to finish suhur. The fast starts at true dawn, the time marked as Fajr.",
    references: ['fasting'],
  },
  midnight: {
    kind: 'marker',
    meaning: "Islamic midnight is halfway from sunset to true dawn. Its clock time changes through the year.",
    practice: "Use it as a night-time reference. Check your school's Isha guide for the prayer window.",
    references: ['midnight'],
  },
  sunrise: {
    kind: 'marker',
    meaning: "Sunrise marks the end of Fajr. Some timetables list a cutoff a few minutes before the sun actually rises.",
    practice: "Finish Fajr by your timetable's cutoff. On a Sunni timetable, wait until the separate sunrise caution ends to begin Duha.",
    references: ['daily', 'solar'],
  },
  sunrisePause: {
    kind: 'caution',
    meaning: "This is the time from sunrise until the sun has risen clear of the horizon.",
    practice: "Wait for the caution to end before starting a voluntary prayer with no particular cause.",
    references: ['solar'],
  },
  noonPause: {
    kind: 'caution',
    meaning: "This is the brief pause when the sun is at its highest point, before it starts to decline.",
    practice: "Wait until the sun has passed its highest point before starting a voluntary prayer. Dhuhr begins after the sun passes that point.",
    references: ['solar'],
  },
  sunsetPause: {
    kind: 'caution',
    meaning: "This is the time late in the afternoon, when the sun is low and nearing the horizon.",
    practice: "Wait until sunset to start a voluntary prayer with no particular cause. If today's Asr is still due, pray it before sunset.",
    references: ['solar'],
  },
};

const shafiiPause = "Wait for the caution to end before starting a voluntary prayer with no particular cause. A prayer with an existing cause, such as greeting the mosque when you enter, is an exception.";

const fridayGreeting = "If you arrive during the sermon, pray two brief rak'ahs to greet the mosque, then sit and listen.";

const variations = {
  hanafi: {
    jummah: {
      note: "Four rak'ahs before Jumu'ah and four after are confirmed Sunnah. If you arrive during the sermon, sit and listen.",
      references: ['fridayRakats', 'missedFriday', 'hanafiFriday', 'fridayArrival'],
    },
    fajr: { note: "Finish both rak'ahs before sunrise. If the sun rises while you are still praying Fajr, make it up after the sunrise caution.", references: ['daily', 'hanafiSunrise'] },
    asr: { practice: "Pray four rak'ahs with quiet recitation. The later Hanafi timetable starts when an object's shadow has grown by twice its height from its length at noon. Some Hanafi authorities use the earlier start.", references: ['daily', 'hanafiAsr'] },
    isha: { note: "Pray before Islamic midnight when you can. Isha remains due until true dawn.", references: ['daily', 'hanafiIsha'] },
    ishraq: { note: "Hanafi books generally treat Ishraq as Duha prayed early. Some teachers distinguish the early and later forms.", references: ['hanafiDuha'] },
    duha: { references: ['hanafiDuha', 'duha'] },
    awwabin: { practice: "Pray after Maghrib and before Isha. You can offer six voluntary rak'ahs in pairs.", references: ['hanafiVoluntary'] },
    witr: {
      meaning: "Witr is the odd-numbered prayer after Isha. In Hanafi practice it is wajib, which means required.",
      practice: "Pray three rak'ahs in one prayer. Sit for tashahhud after the second, then stand for the third. After reciting al-Fatihah and another surah in the third rak'ah, say another takbir and recite qunut before bowing. End with salam after the third.",
      references: ['hanafiWitr'],
    },
    tarawih: { note: "A common Hanafi practice is twenty rak'ahs in ten pairs.", references: ['tarawihTime', 'tarawihCount'] },
    sunrisePause: { practice: "Wait until the caution ends before praying. If you missed Fajr, you can make it up once the sun has risen clear of the horizon.", references: ['hanafiSolar', 'hanafiSunrise'] },
    noonPause: { practice: "Wait until the sun starts to decline before praying, including if you have a prayer to make up.", references: ['hanafiSolar'] },
    sunsetPause: { practice: "Wait until sunset to begin a voluntary or makeup prayer. Today's Asr is the exception if it is still due.", references: ['hanafiSolar', 'solar'] },
    midnight: { note: "In the Hanafi school, delaying Isha beyond the midpoint is disliked. Its time continues until true dawn.", references: ['midnight', 'hanafiIsha'] },
  },
  maliki: {
    jummah: {
      note: "The Maliki school leaves the number of voluntary rak'ahs before Jumu'ah open. If you arrive during the sermon, sit and listen.",
      references: ['fridayRakats', 'missedFriday', 'malikiVoluntary', 'fridayArrival'],
    },
    fajr: { note: "The Maliki school recommends a quiet qunut in the second rak'ah, preferably before bowing.", references: ['daily', 'dawnQunut'] },
    duha: { practice: "Pray at least two rak'ahs. If you want to pray more, offer them in pairs. Eight rak'ahs is the usual upper limit in the Maliki school.", references: ['malikiVoluntary'] },
    awwabin: { practice: "Pray after Maghrib in pairs. Two rak'ahs are recommended and six are preferred in the Maliki school.", references: ['malikiVoluntary'] },
    witr: { practice: "After Isha, pray two rak'ahs of Shaf' and finish with salam. Then pray one rak'ah of Witr on its own. Finish before true dawn.", references: ['malikiVoluntary'] },
    tarawih: { note: "Twenty rak'ahs is a common Maliki practice. Thirty-six is also a traditional Maliki count.", references: ['tarawihTime', 'tarawihCount'] },
  },
  shafii: {
    jummah: { note: fridayGreeting, references: ['fridayRakats', 'missedFriday', 'fridayArrival'] },
    fajr: { note: "The Shafi'i school recommends qunut after rising from the bow in the second rak'ah.", references: ['daily', 'dawnQunut'] },
    asr: { practice: "Pray four rak'ahs with quiet recitation. The window begins when an object's shadow has grown by its own height from its length at noon.", references: ['daily', 'shafiiAsr'] },
    awwabin: { references: ['shafiiVoluntary'] },
    tahajjud: { note: "If you have already prayed Witr, you can still get up and pray Tahajjud in pairs. Keep the first Witr as your Witr for the night.", references: ['shafiiNight', 'tahajjud'] },
    witr: { practice: "After Isha and before true dawn, pray two rak'ahs and end with salam, then pray one on its own. One rak'ah also suffices. In the second half of Ramadan, qunut after rising from the bow is recommended.", references: ['shafiiNight', 'witrQunut'] },
    sunrisePause: { practice: shafiiPause, references: ['shafiiSolar'] },
    noonPause: { practice: shafiiPause, note: "The Shafi'i school makes an exception for solar noon on Friday.", references: ['shafiiSolar'] },
    sunsetPause: { practice: shafiiPause, note: "If today's Asr is still due, pray it before sunset.", references: ['shafiiSolar'] },
  },
  hanbali: {
    jummah: { note: fridayGreeting, references: ['fridayRakats', 'missedFriday', 'fridayArrival'] },
    ishraq: { note: "Ishraq counts as Duha prayed at the beginning of its time.", references: ['hanbaliDuha'] },
    duha: { references: ['hanbaliDuha', 'duha'] },
    witr: { practice: "After Isha and before true dawn, you can pray two rak'ahs, say salam, then pray one. Qunut is recommended in Witr. The usual Hanbali placement is after rising from the bow.", references: ['witr', 'hanbaliWitr', 'witrQunut'] },
    tarawih: { note: "Pray the regular Sunnah of Isha before Tarawih.", references: ['tarawihTime'] },
    sunrisePause: { references: ['hanbaliSolar'] },
    noonPause: { references: ['hanbaliSolar'] },
    sunsetPause: { references: ['hanbaliSolar'] },
  },
  jafari: {
    jummah: {
      meaning: "In Sistani's rulings, during the occultation you fulfil the Friday obligation by praying either a valid Jumu'ah or Dhuhr.",
      practice: "If you choose Jumu'ah, find a congregation that meets your local Ja'fari authority's conditions. Pray two rak'ahs behind the imam after the two sermons. You can choose to pray Dhuhr at its usual time.",
      references: ['jafariFriday'],
    },
    fajr: { practice: "Pray two rak'ahs and finish before sunrise. Sistani recommends qunut before bowing in the second rak'ah.", references: ['jafariDaily', 'jafariForm'] },
    dhuhr: { note: "The midday and afternoon prayers share a window. Pray Dhuhr first, then you may pray Asr.", references: ['jafariDaily', 'jafariForm'] },
    asr: { practice: "Pray four rak'ahs with quiet recitation. Pray Dhuhr first. You may then pray Asr within the shared window, which ends at sunset.", references: ['jafariDaily', 'jafariForm'] },
    maghrib: { practice: "Pray three rak'ahs. Sistani's obligatory precaution is to wait until the redness in the eastern sky has passed overhead. Pray Maghrib before Isha.", references: ['jafariEvening', 'jafariForm'] },
    isha: { meaning: "Isha is the evening prayer. Sistani gives Maghrib and Isha a shared evening window, with Maghrib ordinarily prayed first.",
      practice: "Pray four rak'ahs after Maghrib. The usual deadline is Islamic midnight. Sistani gives separate rules for missed prayers and for people with an excuse.", references: ['jafariEvening', 'jafariForm'] },
    imsak: { references: ['jafariFasting'] },
    midnight: { practice: "This is normally the deadline for Maghrib and Isha in Sistani's rulings. Pray both before the midpoint when you can.", references: ['jafariEvening', 'jafariNight'] },
    sunrise: { practice: "Finish the two obligatory rak'ahs of Fajr before sunrise.", references: ['jafariDaily'] },
  },
};

const jafariOnly = ['maghribNafila', 'ghufayla', 'ishaNafila', 'layl', 'jafariWitr', 'ramadanNafila'];
const sunniOnly = ['ishraq', 'duha', 'awwabin', 'tahajjud', 'witr', 'tarawih', 'sunrisePause', 'noonPause', 'sunsetPause'];

function dailyPrayerIds() {
  return Object.keys(obligatory);
}

function guideFor(id, school) {
  const tradition = schools.includes(school) ? school : 'common';
  if (tradition === 'jafari' ? sunniOnly.includes(id) : jafariOnly.includes(id)) return null;
  if (tradition === 'maliki' && id === 'noonPause') return null;
  const isDaily = Object.prototype.hasOwnProperty.call(obligatory, id);
  if (!isDaily && !Object.prototype.hasOwnProperty.call(supplementary, id)) return null;
  const guide = Object.assign({ kind: 'prayer', references: ['daily'] },
    isDaily ? obligatory[id] : supplementary[id], variations[tradition]?.[id]);
  if (isDaily) {
    const references = dailyCompanionReferences[tradition];
    guide.dailyCompanions = dailyCompanions[tradition][id];
    guide.references = [...new Set(guide.references.concat(references[id] || references.standard))];
  }
  guide.references = guide.references.map(key => ({ name: sources[key][0], url: sources[key][1] }));
  guide.tradition = tradition;
  guide.daily = isDaily;
  return guide;
}

// Reading order for the library; timetable IDs retain their actual day order.
const libraryOrder = [
  'ishraq', 'duha', 'jummah', 'awwabin', 'maghribNafila', 'ghufayla',
  'ishaNafila', 'tarawih', 'ramadanNafila', 'tahajjud', 'witr', 'layl', 'jafariWitr',
  'sunrisePause', 'noonPause', 'sunsetPause', 'imsak', 'sunrise', 'midnight',
];

function guideIndex(timetableRows, school) {
  const used = new Set();
  const primary = [];
  for (const row of Array.isArray(timetableRows) ? timetableRows : []) {
    const id = row?.id;
    if (!used.has(id) && guideFor(id, school)) {
      primary.push(id);
      used.add(id);
    }
  }

  const daily = dailyPrayerIds();
  const sections = [{ key: primary.length ? 'indexTimetable' : 'indexDaily', ids: primary.length ? primary : daily }];
  for (const id of sections[0].ids) used.add(id);
  const candidates = [...new Set([...daily, ...libraryOrder, ...Object.keys(supplementary)])];
  const rest = { prayer: [], caution: [], marker: [] };
  for (const id of candidates) {
    if (used.has(id)) continue;
    const guide = guideFor(id, school);
    if (guide && rest[guide.kind]) rest[guide.kind].push(id);
  }
  if (rest.prayer.length) sections.push({ key: 'indexOtherPrayers', ids: rest.prayer });
  if (rest.caution.length) sections.push({ key: 'indexCautions', ids: rest.caution });
  if (rest.marker.length) sections.push({ key: 'indexMarkers', ids: rest.marker });
  return sections;
}

if (typeof module !== 'undefined') module.exports = { dailyPrayerIds, guideFor, guideIndex };
