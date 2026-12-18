class SunnahInfo {
  const SunnahInfo({
    required this.id,
    required this.title,
    required this.arabic,
    required this.rakaatText,
    required this.hukum,
    required this.windowText,
    required this.virtue,
    required this.dalilTitle,
    this.scheduled = true,
  });

  final String id;
  final String title;
  final String arabic;
  final String rakaatText;
  final String hukum;
  final String windowText;
  final String virtue;
  final String dalilTitle;
  final bool scheduled;

  static const qabliyahSubuh = SunnahInfo(
    id: 'qabliyah_subuh',
    title: 'Qabliyah Subuh (Sunnah Fajar)',
    arabic: 'سُنَّةُ الْفَجْرِ',
    rakaatText: '2 rakaat, 1× salam',
    hukum: "Mu'akkad — sangat ditekankan",
    windowText: 'Setelah masuk waktu Subuh (pengingat 5 menit setelah adzan)',
    virtue: 'Lebih baik dari dunia dan seisinya (HR. Muslim 724).',
    dalilTitle: 'Dua rakaat sebelum Subuh',
  );

  static const qabliyahDhuhr = SunnahInfo(
    id: 'qabliyah_dhuhr',
    title: 'Qabliyah Dzuhur',
    arabic: 'رَاتِبَةُ الظُّهْرِ الْقَبْلِيَّةُ',
    rakaatText: '4 rakaat, 2× salam',
    hukum: "Mu'akkad (bagian dari 12 rakaat)",
    windowText: 'Setelah masuk waktu Dzuhur (pengingat 5 menit setelah adzan)',
    virtue:
        'Sebahagian dari 12 rakaat yang dijanjikan rumah di surga (HR. Muslim 728).',
    dalilTitle: 'Empat rakaat sebelum Dzuhur',
  );

  static const baDiyahDhuhr = SunnahInfo(
    id: 'badiyah_dhuhr',
    title: "Ba'diyah Dzuhur",
    arabic: 'رَاتِبَةُ الظُّهْرِ الْبَعْدِيَّةُ',
    rakaatText: '2 rakaat, 1× salam',
    hukum: "Mu'akkad (bagian dari 12 rakaat)",
    windowText: 'Segera setelah Dzuhur',
    virtue:
        'Sebahagian dari 12 rakaat yang dijanjikan rumah di surga (HR. Muslim 728).',
    dalilTitle: '12 rakaat rawatib',
  );

  static const qabliyahAshar = SunnahInfo(
    id: 'qabliyah_ashar',
    title: 'Qabliyah Ashar',
    arabic: 'رَاتِبَةُ الْعَصْرِ الْقَبْلِيَّةُ',
    rakaatText: '4 rakaat, 2× salam',
    hukum: 'Ghairu mu\'akkad — dianjurkan',
    windowText: 'Setelah masuk waktu Ashar (pengingat 5 menit setelah adzan)',
    virtue:
        '“Allah merahmati orang yang shalat 4 rakaat sebelum Ashar.” (HR. Abu Dawud 1271, Tirmidzi 430)',
    dalilTitle: 'Empat rakaat sebelum Ashar',
  );

  static const qabliyahMaghrib = SunnahInfo(
    id: 'qabliyah_maghrib',
    title: 'Qabliyah Maghrib',
    arabic: 'رَاتِبَةُ الْمَغْرِبِ الْقَبْلِيَّةُ',
    rakaatText: '2 rakaat, 1× salam',
    hukum: 'Ghairu mu\'akkad — dianjurkan',
    windowText:
        'Setelah masuk waktu Maghrib (pengingat 2 menit setelah adzan; jeda iqamah singkat)',
    virtue: '“Shalatlah 2 rakaat sebelum Maghrib.” (HR. Bukhari 1183)',
    dalilTitle: 'Dua rakaat sebelum Maghrib',
  );

  static const baDiyahMaghrib = SunnahInfo(
    id: 'badiyah_maghrib',
    title: "Ba'diyah Maghrib",
    arabic: 'رَاتِبَةُ الْمَغْرِبِ الْبَعْدِيَّةُ',
    rakaatText: '2 rakaat, 1× salam',
    hukum: "Mu'akkad (bagian dari 12 rakaat)",
    windowText: 'Segera setelah Maghrib',
    virtue:
        'Sebahagian dari 12 rakaat yang dijanjikan rumah di surga (HR. Muslim 728).',
    dalilTitle: '12 rakaat rawatib',
  );

  static const baDiyahIsya = SunnahInfo(
    id: 'badiyah_isya',
    title: "Ba'diyah Isya",
    arabic: 'رَاتِبَةُ الْعِشَاءِ الْبَعْدِيَّةُ',
    rakaatText: '2 rakaat, 1× salam',
    hukum: "Mu'akkad (bagian dari 12 rakaat)",
    windowText: 'Segera setelah Isya',
    virtue:
        'Sebahagian dari 12 rakaat yang dijanjikan rumah di surga (HR. Muslim 728).',
    dalilTitle: '12 rakaat rawatib',
  );

  static const baDiyahJumat = SunnahInfo(
    id: 'badiyah_jumat',
    title: "Ba'diyah Jumat",
    arabic: 'رَاتِبَةُ الْجُمُعَةِ الْبَعْدِيَّةُ',
    rakaatText: '4 rakaat, 2× salam',
    hukum: 'Sunnah Jumat',
    windowText: 'Segera setelah shalat Jumat',
    virtue:
        '“Apabila kalian shalat Jumat, shalatlah empat rakaat sesudahnya.” (HR. Muslim 881)',
    dalilTitle: 'Shalat empat rakaat setelah Jumat',
  );

  static const dhuha = SunnahInfo(
    id: 'dhuha',
    title: 'Shalat Dhuha',
    arabic: 'صَلَاةُ الضُّحَى',
    rakaatText:
        'Minimal 2 rakaat (boleh 4–8, 2× salam tiap 2 rakaat)',
    hukum: 'Sunnah',
    windowText: 'Mulai Syuruq + 20 menit hingga ±10 menit sebelum Dzuhur',
    virtue:
        '2 rakaat Dhuha mencukupi sedekah seluruh persendian (HR. Muslim 720). Pada awal waktunya juga pahala haji-umrah sempurna bagi yang menunggu Syuruq dengan dzikir (HR. Tirmidzi 586).',
    dalilTitle: 'Dhuha: dua rakaat',
  );

  static const tahajjud = SunnahInfo(
    id: 'tahajjud',
    title: 'Tahajjud (Qiyamul Lail)',
    arabic: 'قِيَامُ اللَّيْلِ',
    rakaatText:
        '2 rakaat + salam, diulang sesuai kemampuan; tutup dengan Witir',
    hukum: 'Sunnah — paling utama pada sepertiga malam terakhir',
    windowText:
        'Setelah tidur, mulai awal sepertiga malam terakhir (Maghrib–Subuh lokasi) hingga sebelum Subuh. Yang khawatir tidak terbangun boleh witir sebelum tidur (HR. Muslim 755)',
    virtue:
        'Shalat terbaik setelah fardhu (HR. Muslim 1163); Allah turun ke langit dunia pada sepertiga malam terakhir (HR. Bukhari 1145, Muslim 758). Abu Bakar berwitir di awal malam, Umar di akhir malam (HR. Abu Dawud 1434).',
    dalilTitle: 'Qiyamul Lail',
  );

  static const witir = SunnahInfo(
    id: 'witir',
    title: 'Shalat Witir',
    arabic: 'الْوِتْرُ',
    rakaatText: '1, 3, atau 5 rakaat (ganjil) — salam di akhir',
    hukum: "Sunnah mu'akkad",
    windowText: 'Setelah Isya hingga sebelum Subuh; jadikan penutup malam',
    virtue: '“Jadikan akhir shalat malam kalian Witir.” (HR. Bukhari 998, Muslim 751)',
    dalilTitle: 'Witir itu benar',
  );

  static const tarawih = SunnahInfo(
    id: 'tarawih',
    title: 'Shalat Tarawih',
    arabic: 'صَلَاة التَّرَاوِيح',
    rakaatText:
        '2 rakaat + salam, diulang (umumnya 8 atau 20 rakaat + Witir menurut kebiasaan setempat)',
    hukum: 'Sunnah pada bulan Ramadhan',
    windowText: 'Setelah Isya hingga sebelum Subuh, bulan Ramadhan saja',
    virtue: 'Diampuni dosa yang telah lalu (HR. Bukhari 2008, Muslim 759).',
    dalilTitle: 'Tarawih di bulan Ramadhan',
  );

  static const tahiyatulMasjid = SunnahInfo(
    id: 'tahiyatul_masjid',
    title: 'Tahiyatul Masjid',
    arabic: 'تَحِيَّةُ الْمَسْجِدِ',
    rakaatText: '2 rakaat, 1× salam',
    hukum: 'Sunnah setiap masuk masjid',
    windowText: 'Tidak terjadwal — saat masuk masjid',
    virtue: '“Hendaknya ia shalat dua rakaat sebelum duduk.” (HR. Bukhari 1163, Muslim 714)',
    dalilTitle: 'Tahiyatul Masjid dua rakaat',
    scheduled: false,
  );

  static const istikharah = SunnahInfo(
    id: 'istikharah',
    title: 'Istikharah',
    arabic: 'صَلَاةُ الِاسْتِخَارَةِ',
    rakaatText: '2 rakaat di luar shalat fardhu, lalu berdoa',
    hukum: 'Sunnah saat hendak menentukan pilihan',
    windowText: 'Tidak terjadwal — saat membutuhkan petunjuk',
    virtue: 'Nabi ﷺ mengajarkan doa istikharah untuk semua perkara (HR. Bukhari 6382).',
    dalilTitle: 'Istikharah dua rakaat',
    scheduled: false,
  );

  static const kusuf = SunnahInfo(
    id: 'kusuf',
    title: 'Shalat Gerhana (Kusuf/Khusuf)',
    arabic: 'صَلَاةُ الْكُسُوفِ وَالْخُسُوفِ',
    rakaatText:
        '2 rakaat dengan bacaan panjang, dianjurkan berjamaah di masjid',
    hukum: "Sunnah mu'akkad saat gerhana",
    windowText: 'Hanya saat terjadi gerhana matahari/bulan',
    virtue:
        '“Apabila kalian melihatnya, berdoalah, bertakbirlah, shalatlah, dan bersedekahlah.” (HR. Bukhari 1040, Muslim 901)',
    dalilTitle: 'Shalat gerhana',
    scheduled: false,
  );

  static const rawatibMuakkad = <SunnahInfo>[
    qabliyahSubuh,
    qabliyahDhuhr,
    baDiyahDhuhr,
    baDiyahMaghrib,
    baDiyahIsya,
  ];

  static const allScheduled = <SunnahInfo>[
    qabliyahSubuh,
    qabliyahDhuhr,
    baDiyahDhuhr,
    qabliyahAshar,
    qabliyahMaghrib,
    baDiyahMaghrib,
    baDiyahIsya,
    baDiyahJumat,
    dhuha,
    tahajjud,
    witir,
    tarawih,
  ];

  static const unscheduled = <SunnahInfo>[
    tahiyatulMasjid,
    istikharah,
    kusuf,
  ];

  static SunnahInfo? byId(String id) {
    for (final info in allScheduled) {
      if (info.id == id) return info;
    }
    for (final info in unscheduled) {
      if (info.id == id) return info;
    }
    return null;
  }
}

/// Praktik para sahabat, ditampilkan per kategori shalat sunnah.
class SahabatPractice {
  const SahabatPractice(this.title, this.detail, this.source);

  final String title;
  final String detail;
  final String source;
}

class SunnahCategory {
  const SunnahCategory({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.infoIds,
    required this.practices,
  });

  final String id;
  final String title;
  final String subtitle;
  final List<String> infoIds;
  final List<SahabatPractice> practices;
}

/// Pengelompokan sunnah agar layar tidak menjadi daftar panjang yang ramai.
/// Urutannya mengikuti ritme hari: rawatib → malam → pagi → kebutuhan.
class SunnahCategories {
  SunnahCategories._();

  static const rawatib = SunnahCategory(
    id: 'rawatib',
    title: 'Rawatib harian',
    subtitle:
        "Mengiringi shalat wajib — 12 rakaat mu'akkad dan tambahan opsional.",
    infoIds: <String>[
      'qabliyah_subuh',
      'qabliyah_dhuhr',
      'badiyah_dhuhr',
      'qabliyah_ashar',
      'qabliyah_maghrib',
      'badiyah_maghrib',
      'badiyah_isya',
      'badiyah_jumat',
    ],
    practices: <SahabatPractice>[
      SahabatPractice(
        'Aisyah tidak meninggalkan rawatib Nabi ﷺ',
        'Aisyah radhiyallahu ‘anha berkata: Nabi ﷺ tidak pernah meninggalkan empat rakaat '
            'sebelum Dzuhur dan dua rakaat sebelum Subuh.',
        'HR. Bukhari no. 1182',
      ),
      SahabatPractice(
        'Ummu Habibah meriwayatkan janji rumah di surga',
        'Ummu Habibah radhiyallahu ‘anha mendengar Nabi ﷺ bersabda: barang siapa shalat dua belas '
            'rakaat dalam sehari semalam, akan dibangunkan baginya rumah di surga.',
        'HR. Muslim no. 728',
      ),
    ],
  );

  static const malam = SunnahCategory(
    id: 'malam',
    title: 'Shalat malam',
    subtitle:
        'Tahajjud, Witir, dan Tarawih — mengikuti kemampuan, bukan target yang memberatkan.',
    infoIds: <String>['tahajjud', 'witir', 'tarawih'],
    practices: <SahabatPractice>[
      SahabatPractice(
        'Abu Bakar memilih witir di awal malam',
        'Nabi ﷺ bertanya kepada Abu Bakar: ‘Kapan engkau berwitir?’ Ia menjawab: ‘Aku berwitir di awal '
            'malam.’ Nabi ﷺ bersabda: ‘Orang ini mengambil jalan kehati-hatian.’',
        'HR. Abu Dawud no. 1434 — sahih menurut Al-Albani',
      ),
      SahabatPractice(
        'Umar memilih witir di akhir malam',
        'Umar radhiyallahu ‘anhu menjawab: ‘Di akhir malam.’ Nabi ﷺ bersabda: ‘Orang ini mengambil '
            'jalan kekuatan.’',
        'HR. Abu Dawud no. 1434',
      ),
      SahabatPractice(
        'Umar membangunkan keluarganya',
        'Pada akhir malam Umar membangunkan keluarganya seraya berkata: ‘Shalat, shalat!’ Lalu ia '
            'membaca: ‘Dan perintahkanlah keluargamu mendirikan shalat…’ (QS. Thaha: 132).',
        'Muwatta Malik no. 259 — atsar sahih',
      ),
      SahabatPractice(
        'Abdullah bin Umar menghidupkan malam',
        'Nabi ﷺ bersabda: ‘Sebaik-baik lelaki adalah Abdullah, seandainya ia shalat malam.’ Setelah itu '
            'Abdullah bin Umar hanya tidur sedikit di malam hari dan menghidupkan malam dengan shalat.',
        'HR. Bukhari no. 1121 & 3738, Muslim no. 2479a',
      ),
      SahabatPractice(
        'Umar menghidupkan Tarawih berjamaah',
        'Umar mengumpulkan orang-orang untuk shalat Tarawih berjamaah di masjid, lalu berkata: '
            '‘Sebaik-baik bid‘ah adalah ini.’',
        'HR. Bukhari no. 2010',
      ),
    ],
  );

  static const pagi = SunnahCategory(
    id: 'pagi',
    title: 'Dhuha & pagi',
    subtitle: 'Sedekah seluruh persendian dan wasiat yang dijaga para sahabat.',
    infoIds: <String>['dhuha'],
    practices: <SahabatPractice>[
      SahabatPractice(
        'Abu Hurairah menjaga wasiat Dhuha',
        'Kekasihku ﷺ mewasiatkan kepadaku tiga hal: puasa tiga hari setiap bulan, dua rakaat Dhuha, '
            'dan agar aku berwitir sebelum tidur.',
        'HR. Bukhari no. 1178, Muslim no. 721',
      ),
      SahabatPractice(
        'Aisyah menyaksikan Dhuha Nabi ﷺ',
        'Aisyah radhiyallahu ‘anha berkata: Rasulullah ﷺ shalat Dhuha empat rakaat dan menambah '
            'sesuai kehendak Allah.',
        'HR. Muslim no. 719',
      ),
    ],
  );

  static const kebutuhan = SunnahCategory(
    id: 'kebutuhan',
    title: 'Saat dibutuhkan',
    subtitle: 'Tanpa alarm — dikerjakan sesuai keadaan dan kebutuhan.',
    infoIds: <String>['tahiyatul_masjid', 'istikharah', 'kusuf'],
    practices: <SahabatPractice>[
      SahabatPractice(
        'Jabir belajar istikharah dari Nabi ﷺ',
        'Nabi ﷺ mengajarkan kami istikharah dalam segala perkara, sebagaimana beliau mengajarkan '
            'surat dari Al-Qur\'an.',
        'HR. Bukhari no. 6382',
      ),
      SahabatPractice(
        'Tahiyatul Masjid sebelum duduk',
        'Apabila salah seorang dari kalian masuk masjid, hendaknya ia shalat dua rakaat sebelum duduk.',
        'HR. Bukhari no. 1163, Muslim no. 714',
      ),
      SahabatPractice(
        'Shalat gerhana dan sedekah',
        'Apabila kalian melihat gerhana, berdoalah, bertakbirlah, shalatlah, dan bersedekahlah.',
        'HR. Bukhari no. 1040, Muslim no. 901',
      ),
    ],
  );

  static const all = <SunnahCategory>[rawatib, malam, pagi, kebutuhan];

  static SunnahCategory? byId(String id) {
    for (final category in all) {
      if (category.id == id) return category;
    }
    return null;
  }

  static SunnahCategory? forInfo(String infoId) {
    for (final category in all) {
      if (category.infoIds.contains(infoId)) return category;
    }
    return null;
  }
}

/// Doa istikharah (HR. Bukhari 6382) — ditampilkan pada kartu Istikharah.
class IstikharahDoa {
  IstikharahDoa._();

  static const arabic =
      'اللَّهُمَّ إِنِّي أَسْتَخِيرُكَ بِعِلْمِكَ وَأَسْتَقْدِرُكَ بِقُدْرَتِكَ وَأَسْأَلُكَ مِنْ فَضْلِكَ '
      'الْعَظِيمِ فَإِنَّكَ تَقْدِرُ وَلَا أَقْدِرُ وَتَعْلَمُ وَلَا أَعْلَمُ وَأَنْتَ عَلَّامُ الْغُيُوبِ، '
      'اللَّهُمَّ إِنْ كُنْتَ تَعْلَمُ أَنَّ هَذَا الْأَمْرَ خَيْرٌ لِي فِي دِينِي وَمَعَاشِي '
      'وَعَاقِبَةِ أَمْرِي فَاقْدُرْهُ لِي وَيَسِّرْهُ لِي ثُمَّ بَارِكْ لِي فِيهِ، وَإِنْ كُنْتَ '
      'تَعْلَمُ أَنَّ هَذَا الْأَمْرَ شَرٌّ لِي فِي دِينِي وَمَعَاشِي وَعَاقِبَةِ أَمْرِي '
      'فَاصْرِفْهُ عَنِّي وَاصْرِفْنِي عَنْهُ وَاقْدُرْ لِيَ الْخَيْرَ حَيْثُ كَانَ ثُمَّ أَرْضِنِي بِهِ';

  static const translation =
      'Ya Allah, aku beristikharah kepada-Mu dengan ilmu-Mu dan memohon kekuatan dengan '
      'kekuasaan-Mu, dan aku memohon karunia-Mu yang agung. Sesungguhnya Engkau Maha Kuasa '
      'dan aku tidak kuasa; Engkau Maha Mengetahui dan aku tidak mengetahui; Engkau Maha '
      'Mengetahui yang gaib. Ya Allah, jika Engkau mengetahui bahwa urusan ini baik bagiku '
      'dalam agama, kehidupanku, dan akhir perkaraku, takdirkanlah untukku, mudahkanlah '
      'bagiku, lalu berkahilah aku padanya. Dan jika Engkau mengetahui bahwa urusan ini '
      'buruk bagiku dalam agama, kehidupanku, dan akhir perkaraku, jauhkanlah ia dariku dan '
      'jauhkan aku darinya, dan takdirkanlah kebaikan untukku di mana pun ia berada, '
      'kemudian jadikanlah aku ridha dengannya.';

  static const latin =
      '“Allaahumma innii astakhiiruka bi‘ilmika wa astaqdiruka biqudratika wa as\'aluka '
      'min fadhlikal ‘azhiim, fa innaka taqdiru wa laa aqdiru, wa ta‘lamu wa laa a‘lamu, '
      'wa anta ‘allaamul ghuyuub. Allaahumma in kunta ta‘lamu anna haadzaa al-amra khairun '
      'lii fii diinii wa ma‘aasyii wa ‘aaqibati amrii faqdurhu lii wa yassirhu lii tsumma '
      'baarik lii fiih, wa in kunta ta‘lamu anna haadzaa al-amra syarrun lii fii diinii '
      'wa ma‘aasyii wa ‘aaqibati amrii fashrifhu ‘annii wash-rifnii ‘anhu waqdur liyal '
      'khaira haitsu kaana tsumma ardhinii bih.”';
}
