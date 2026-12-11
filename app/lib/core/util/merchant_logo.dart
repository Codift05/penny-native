/// Logo merchant yang dibundel di `assets/merchant/` (sumber dan lisensi:
/// `assets/merchant/SUMBER.md`) Ikon kategori ada di
/// `kategori.dart` (`ikonKategori`).
///
/// Logo **hanya** ditampilkan untuk merchant yang diketik atau dipilih user
/// sendiri. Penny tidak pernah menebak merchant dari nama preset: "Kopi"
/// tidak otomatis jadi Starbucks, karena itu berarti mengarang data.
library;

class LogoMerchant {
  /// Nama berkas tanpa ekstensi di `assets/merchant/`.
  final String id;

  /// Nama tampilan, juga yang diisikan ke kolom merchant saat dipilih.
  final String nama;

  /// Bentuk ternormalisasi (huruf kecil, tanpa spasi/tanda baca) yang
  /// dianggap merchant yang sama.
  final List<String> alias;

  /// Alias yang hanya cocok bila **seluruh** teks merchant sama persis.
  /// Untuk nama merek yang juga kata sehari-hari ("Dana darurat" bukan
  /// DANA, "Ayam Jago" bukan Bank Jago, "Warung Tri" bukan operator Tri).
  final List<String> persis;

  /// Kata bantu untuk menyaring pemilih logo saja ("bank", "kopi"), tidak
  /// pernah dipakai mencocokkan merchant.
  final List<String> cari;

  const LogoMerchant(
    this.id,
    this.nama,
    this.alias, {
    this.persis = const [],
    this.cari = const [],
  });

  String get aset => 'assets/merchant/$id.png';
}

/// Urutan = urutan tampil di pemilih merchant: yang paling sering dipakai
/// harian di Indonesia lebih dulu.
const List<LogoMerchant> daftarLogoMerchant = [
  LogoMerchant('indomaret', 'Indomaret', ['indomaret']),
  LogoMerchant('alfamart', 'Alfamart', ['alfamart']),
  LogoMerchant('gojek', 'Gojek', [
    'gojek',
    'gofood',
    'goride',
    'gocar',
    'gosend',
    'gopay',
    'gomart',
  ]),
  LogoMerchant('grab', 'Grab', [
    'grab',
    'grabfood',
    'grabbike',
    'grabcar',
    'grabmart',
  ]),
  LogoMerchant('shopee', 'Shopee', ['shopee', 'shopeefood', 'shopeepay']),
  LogoMerchant('tokopedia', 'Tokopedia', ['tokopedia', 'tokped']),
  LogoMerchant('kopikenangan', 'Kopi Kenangan', ['kopikenangan']),
  LogoMerchant('fore', 'Fore Coffee', ['fore', 'forecoffee']),
  LogoMerchant('starbucks', 'Starbucks', ['starbucks', 'sbux']),
  LogoMerchant('pertamina', 'Pertamina', [
    'pertamina',
    'pertalite',
    'pertamax',
    'spbu',
  ]),
  LogoMerchant('shell', 'Shell', ['shell']),
  LogoMerchant('pln', 'PLN', ['pln', 'listrikpln', 'tokenpln', 'tokenlistrik']),
  LogoMerchant('ovo', 'OVO', ['ovo']),
  LogoMerchant('mcdonalds', "McDonald's", ['mcdonalds', 'mcd', 'mekdi']),
  LogoMerchant('kfc', 'KFC', ['kfc']),
  LogoMerchant('burgerking', 'Burger King', ['burgerking']),
  LogoMerchant('bukalapak', 'Bukalapak', ['bukalapak']),
  LogoMerchant('netflix', 'Netflix', ['netflix']),
  LogoMerchant('spotify', 'Spotify', ['spotify']),
  LogoMerchant('youtube', 'YouTube', ['youtube', 'youtubepremium']),
  // Minimarket dan belanja harian.
  LogoMerchant(
    'alfamidi',
    'Alfamidi',
    ['alfamidi'],
    cari: ['belanja', 'toko', 'minimarket'],
  ),
  LogoMerchant(
    'lawson',
    'Lawson',
    ['lawson'],
    cari: ['belanja', 'toko', 'minimarket'],
  ),
  LogoMerchant(
    'familymart',
    'FamilyMart',
    ['familymart'],
    cari: ['belanja', 'toko', 'minimarket'],
  ),
  LogoMerchant(
    'circlek',
    'Circle K',
    ['circlek'],
    cari: ['belanja', 'toko', 'minimarket'],
  ),
  LogoMerchant(
    'hypermart',
    'Hypermart',
    ['hypermart'],
    cari: ['belanja', 'toko', 'minimarket'],
  ),
  LogoMerchant(
    'transmart',
    'Transmart',
    ['transmart'],
    cari: ['belanja', 'toko', 'minimarket'],
  ),
  LogoMerchant(
    'lottemart',
    'Lotte Mart',
    ['lottemart'],
    cari: ['belanja', 'toko', 'minimarket'],
  ),
  LogoMerchant(
    'gramedia',
    'Gramedia',
    ['gramedia'],
    cari: ['belanja', 'toko', 'minimarket'],
  ),
  LogoMerchant(
    'matahari',
    'Matahari',
    ['mataharidepartmentstore', 'mataharistore'],
    persis: ['matahari'],
    cari: ['belanja', 'toko', 'minimarket'],
  ),
  LogoMerchant(
    'acehardware',
    'ACE Hardware',
    ['acehardware'],
    persis: ['ace'],
    cari: ['belanja', 'toko', 'minimarket'],
  ),
  LogoMerchant(
    'ikea',
    'IKEA',
    ['ikea'],
    cari: ['belanja', 'toko', 'minimarket'],
  ),
  LogoMerchant(
    'uniqlo',
    'Uniqlo',
    ['uniqlo'],
    cari: ['belanja', 'toko', 'minimarket'],
  ),
  LogoMerchant(
    'hm',
    'H&M',
    ['handm'],
    persis: ['hm'],
    cari: ['belanja', 'toko', 'minimarket'],
  ),
  LogoMerchant(
    'zara',
    'Zara',
    ['zarastore'],
    persis: ['zara'],
    cari: ['belanja', 'toko', 'minimarket'],
  ),
  LogoMerchant(
    'nike',
    'Nike',
    ['nike'],
    cari: ['belanja', 'toko', 'minimarket'],
  ),
  LogoMerchant(
    'adidas',
    'Adidas',
    ['adidas'],
    cari: ['belanja', 'toko', 'minimarket'],
  ),
  // Belanja online.
  LogoMerchant(
    'lazada',
    'Lazada',
    ['lazada'],
    cari: ['belanja', 'toko', 'minimarket'],
  ),
  LogoMerchant(
    'tiktok',
    'TikTok Shop',
    ['tiktok', 'tiktokshop'],
    cari: ['belanja', 'toko', 'minimarket'],
  ),
  LogoMerchant(
    'aliexpress',
    'AliExpress',
    ['aliexpress'],
    cari: ['belanja', 'toko', 'minimarket'],
  ),
  // Bank dan dompet digital.
  LogoMerchant(
    'bca',
    'BCA',
    ['bca', 'bankbca', 'klikbca', 'mybca'],
    cari: ['bank'],
  ),
  LogoMerchant(
    'mandiri',
    'Bank Mandiri',
    ['bankmandiri', 'livinmandiri'],
    persis: ['mandiri', 'livin'],
    cari: ['bank'],
  ),
  LogoMerchant('bri', 'BRI', ['bri', 'bankbri', 'brimo'], cari: ['bank']),
  LogoMerchant('bni', 'BNI', ['bni', 'bankbni', 'wondr'], cari: ['bank']),
  LogoMerchant('bsi', 'BSI', ['bsi', 'banksyariahindonesia'], cari: ['bank']),
  LogoMerchant(
    'cimb',
    'CIMB Niaga',
    ['cimb', 'cimbniaga', 'octomobile'],
    cari: ['bank'],
  ),
  LogoMerchant(
    'jago',
    'Bank Jago',
    ['bankjago'],
    persis: ['jago'],
    cari: ['bank'],
  ),
  LogoMerchant('seabank', 'SeaBank', ['seabank'], cari: ['bank']),
  LogoMerchant('linkaja', 'LinkAja', ['linkaja'], cari: ['bank', 'ewallet']),
  // Makan dan minum.
  LogoMerchant(
    'janjijiwa',
    'Janji Jiwa',
    ['janjijiwa', 'kopijanjijiwa'],
    cari: ['kopi', 'makan', 'minum'],
  ),
  LogoMerchant(
    'pointcoffee',
    'Point Coffee',
    ['pointcoffee'],
    cari: ['kopi', 'makan', 'minum'],
  ),
  LogoMerchant('mixue', 'Mixue', ['mixue'], cari: ['kopi', 'makan', 'minum']),
  LogoMerchant(
    'jco',
    'J.CO',
    ['jco', 'jcodonuts'],
    cari: ['kopi', 'makan', 'minum'],
  ),
  LogoMerchant(
    'richeese',
    'Richeese Factory',
    ['richeese', 'richeesefactory'],
    cari: ['kopi', 'makan', 'minum'],
  ),
  LogoMerchant(
    'yoshinoya',
    'Yoshinoya',
    ['yoshinoya'],
    cari: ['kopi', 'makan', 'minum'],
  ),
  LogoMerchant(
    'wendys',
    'Wendy\'s',
    ['wendys'],
    cari: ['kopi', 'makan', 'minum'],
  ),
  LogoMerchant(
    'subway',
    'Subway',
    ['subway'],
    cari: ['kopi', 'makan', 'minum'],
  ),
  // Transportasi dan perjalanan.
  LogoMerchant(
    'mrtjakarta',
    'MRT Jakarta',
    ['mrt', 'mrtjakarta'],
    cari: ['transport', 'tiket', 'pesawat'],
  ),
  LogoMerchant(
    'traveloka',
    'Traveloka',
    ['traveloka'],
    cari: ['transport', 'tiket', 'pesawat'],
  ),
  LogoMerchant(
    'tiketcom',
    'tiket.com',
    ['tiketcom'],
    cari: ['transport', 'tiket', 'pesawat'],
  ),
  LogoMerchant(
    'airasia',
    'AirAsia',
    ['airasia'],
    cari: ['transport', 'tiket', 'pesawat'],
  ),
  LogoMerchant(
    'lionair',
    'Lion Air',
    ['lionair'],
    cari: ['transport', 'tiket', 'pesawat'],
  ),
  LogoMerchant(
    'airbnb',
    'Airbnb',
    ['airbnb'],
    cari: ['transport', 'tiket', 'pesawat'],
  ),
  // Pulsa, paket data, internet rumah.
  LogoMerchant(
    'telkomsel',
    'Telkomsel',
    ['telkomsel', 'byu', 'mytelkomsel'],
    persis: ['simpati'],
    cari: ['pulsa', 'paket', 'internet'],
  ),
  LogoMerchant(
    'indosat',
    'Indosat',
    ['indosat', 'im3', 'myim3'],
    cari: ['pulsa', 'paket', 'internet'],
  ),
  LogoMerchant(
    'xl',
    'XL',
    ['xl', 'xlaxiata', 'myxl'],
    cari: ['pulsa', 'paket', 'internet'],
  ),
  LogoMerchant(
    'axis',
    'AXIS',
    ['axisnet', 'pulsaaxis'],
    persis: ['axis'],
    cari: ['pulsa', 'paket', 'internet'],
  ),
  LogoMerchant(
    'smartfren',
    'Smartfren',
    ['smartfren'],
    cari: ['pulsa', 'paket', 'internet'],
  ),
  LogoMerchant(
    'indihome',
    'IndiHome',
    ['indihome'],
    cari: ['pulsa', 'paket', 'internet'],
  ),
  LogoMerchant(
    'biznet',
    'Biznet',
    ['biznet'],
    cari: ['pulsa', 'paket', 'internet'],
  ),
  // Langganan, aplikasi, dan game. Yang namanya diawali merek lain
  // (Apple Music, Google Play) harus di atas mereknya.
  LogoMerchant(
    'applemusic',
    'Apple Music',
    ['applemusic'],
    cari: ['langganan', 'digital', 'game'],
  ),
  LogoMerchant(
    'icloud',
    'iCloud',
    ['icloud', 'icloudplus'],
    cari: ['langganan', 'digital', 'game'],
  ),
  LogoMerchant(
    'apple',
    'Apple',
    ['apple', 'appstore', 'applecom'],
    cari: ['langganan', 'digital', 'game'],
  ),
  LogoMerchant(
    'googleplay',
    'Google Play',
    ['googleplay', 'playstore'],
    cari: ['langganan', 'digital', 'game'],
  ),
  LogoMerchant(
    'google',
    'Google',
    ['google', 'googleone'],
    cari: ['langganan', 'digital', 'game'],
  ),
  LogoMerchant(
    'primevideo',
    'Prime Video',
    ['primevideo', 'amazonprime'],
    cari: ['langganan', 'digital', 'game'],
  ),
  LogoMerchant(
    'vidio',
    'Vidio',
    ['vidio'],
    cari: ['langganan', 'digital', 'game'],
  ),
  LogoMerchant('viu', 'Viu', ['viu'], cari: ['langganan', 'digital', 'game']),
  LogoMerchant(
    'crunchyroll',
    'Crunchyroll',
    ['crunchyroll'],
    cari: ['langganan', 'digital', 'game'],
  ),
  LogoMerchant(
    'cgv',
    'CGV',
    ['cgv'],
    cari: ['langganan', 'digital', 'game', 'bioskop'],
  ),
  LogoMerchant(
    'xxi',
    'Cinema XXI',
    ['xxi', 'cinemaxxi', 'cinema21', 'mtix'],
    cari: ['langganan', 'digital', 'game', 'bioskop'],
  ),
  LogoMerchant(
    'canva',
    'Canva',
    ['canva'],
    cari: ['langganan', 'digital', 'game'],
  ),
  LogoMerchant(
    'openai',
    'ChatGPT',
    ['chatgpt', 'openai'],
    cari: ['langganan', 'digital', 'game'],
  ),
  LogoMerchant(
    'claude',
    'Claude',
    ['claudeai', 'anthropic'],
    persis: ['claude'],
    cari: ['langganan', 'digital', 'game'],
  ),
  LogoMerchant(
    'duolingo',
    'Duolingo',
    ['duolingo'],
    cari: ['langganan', 'digital', 'game'],
  ),
  LogoMerchant(
    'steam',
    'Steam',
    ['steampowered', 'steamgames'],
    persis: ['steam'],
    cari: ['langganan', 'digital', 'game'],
  ),
  LogoMerchant(
    'playstation',
    'PlayStation',
    ['playstation', 'psn', 'psstore'],
    cari: ['langganan', 'digital', 'game'],
  ),
  LogoMerchant(
    'nintendo',
    'Nintendo',
    ['nintendo'],
    cari: ['langganan', 'digital', 'game'],
  ),
  LogoMerchant(
    'xbox',
    'Xbox',
    ['xbox', 'gamepass'],
    cari: ['langganan', 'digital', 'game'],
  ),
];

final _pemisahToken = RegExp(r'[^a-z0-9]+');
final Map<String, LogoMerchant?> _cacheLogo = <String, LogoMerchant?>{};
const int _batasCacheLogo = 512;

List<String> _token(String s) => s
    .toLowerCase()
    .replaceAll("'", '')
    .split(_pemisahToken)
    .where((t) => t.isNotEmpty)
    .toList();

/// Logo untuk teks merchant bebas, atau null bila tidak dikenal.
///
/// Cocok bila satu kata atau rangkaian kata utuh di teks, digabung tanpa
/// spasi, sama dengan alias: "Fore Coffee", "Listrik PLN", "Kopi Kenangan
/// Sudirman", "GoFood". Sengaja tidak memakai "diawali" atau "mengandung"
/// supaya "Shella Bakery" bukan Shell, "Niken Salon" bukan Nike, dan
/// "before" bukan Fore. Alias [LogoMerchant.persis] hanya cocok bila seluruh
/// teks sama persis.
LogoMerchant? cariLogoMerchant(String merchant) {
  if (merchant.isEmpty) return null;
  if (_cacheLogo.containsKey(merchant)) return _cacheLogo[merchant];
  final token = _token(merchant);
  LogoMerchant? hasil;
  if (token.isNotEmpty) {
    final gabung = token.join();
    final rangkaian = <String>{
      for (var i = 0; i < token.length; i++)
        for (var j = i + 1; j <= token.length; j++) token.sublist(i, j).join(),
    };
    for (final l in daftarLogoMerchant) {
      if (l.persis.contains(gabung) || l.alias.any(rangkaian.contains)) {
        hasil = l;
        break;
      }
    }
  }
  if (_cacheLogo.length >= _batasCacheLogo) _cacheLogo.clear();
  _cacheLogo[merchant] = hasil;
  return hasil;
}

/// Logo yang cocok dengan teks yang sedang diketik di pemilih merchant:
/// nama atau aliasnya mengandung teks itu ("ban" untuk bank, "kop" untuk
/// kopi). Teks kosong atau tanpa hasil mengembalikan seluruh daftar.
/// Hanya untuk menyaring tampilan pilihan, bukan untuk menebak merchant.
List<LogoMerchant> saringLogoMerchant(String teks) {
  final q = _token(teks).join();
  if (q.isEmpty) return [...daftarLogoMerchant];
  final cocok = [
    for (final l in daftarLogoMerchant)
      if (_token(l.nama).join().contains(q) ||
          l.alias.any((a) => a.contains(q)) ||
          l.cari.any((a) => a.contains(q)))
        l,
  ];
  return cocok.isEmpty ? [...daftarLogoMerchant] : cocok;
}
