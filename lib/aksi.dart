import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'data.dart';
import 'screens/detail_screen.dart';
import 'theme.dart';
import 'widgets.dart';
import 'screens/login_screen.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
/// Data bersama (state sederhana tanpa database, hilang saat aplikasi di-restart).
/// Nilai awal data contoh. Dipakai saat aplikasi dibuka dan saat [resetSemuaData] dipanggil.
const _saldoAwal = 0;
const _poinAwal = 0;
const _kgTabunganAwal = 0.0;
const _kgTotalAwal = 0.0;
const _kgBulanIniAwal = 0.0;
const _namaAwal = 'Melvin Tan';
const _lokasiAwal = 'Tebet, Jakarta Selatan';
const _kontakAwal = 'melvin.tan@gmail.com';
const _favoritAwal = {'Bank Sampah Maju Jaya', 'TPS 3R Berkah Alam', 'Bank Sampah Sejahtera 08'};
List<(String, String, int)> _riwayatAwal() => [];

/// Satu saldo untuk seluruh aplikasi: tampil sebagai "Saldo Tabungan" di Beranda dan "Dompet Hijau" di Profil.
final saldo = ValueNotifier<int>(_saldoAwal);
final namaPengguna = ValueNotifier<String>(_namaAwal);
final fotoProfil = ValueNotifier<Uint8List?>(null); // foto profil dari kamera atau galeri (null = ikon bawaan)
final lokasiPengguna = ValueNotifier<String>(_lokasiAwal);
final kontakPengguna = ValueNotifier<String>(_kontakAwal); // email atau nomor WhatsApp dari form Login
final riwayat = ValueNotifier<List<(String, String, int)>>(_riwayatAwal());

/// Notifikasi (ikon, judul, isi, waktu). Awalnya kosong, bertambah saat ada kejadian.
final notifikasi = ValueNotifier<List<(IconData, String, String, DateTime)>>([]);

void tambahNotif(IconData ikon, String judul, String isi) =>
    notifikasi.value = [(ikon, judul, isi, DateTime.now()), ...notifikasi.value];

String _waktuNotif(DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'Baru saja';
  if (d.inHours < 1) return '${d.inMinutes} menit lalu';
  if (d.inDays < 1) return '${d.inHours} jam lalu';
  return '${d.inDays} hari lalu';
}

/// Statistik daur ulang (bertambah saat setor sampah).
final kgTabungan = ValueNotifier<double>(_kgTabunganAwal); // Total Daur Ulang di kartu saldo (Beranda)
final kgTotal = ValueNotifier<double>(_kgTotalAwal); // Total terdaur (Profil)
final kgBulanIni = ValueNotifier<double>(_kgBulanIniAwal);

const _levelBatas = [0.0, 50.0, 100.0, 200.0, 350.0];
const _levelNama = ['Pemula Hijau', 'Pejuang Daur', 'Pahlawan Hijau', 'Penyelamat Bumi', 'Penjaga Bumi'];

/// Level dari total kg: nomor level, nama, target kg level berikutnya (null = level tertinggi), nama level berikutnya.
({int no, String nama, double? target, String? berikut}) infoLevel(double kg) {
  var i = 0;
  for (var k = 0; k < _levelBatas.length; k++) {
    if (kg >= _levelBatas[k]) i = k;
  }
  final maks = i == _levelBatas.length - 1;
  return (no: i + 1, nama: _levelNama[i], target: maks ? null : _levelBatas[i + 1], berikut: maks ? null : _levelNama[i + 1]);
}

String kgText(double v) => v.toStringAsFixed(1); // 142.5
String kgRingkas(double v) => v % 1 == 0 ? v.toStringAsFixed(0) : v.toStringAsFixed(1); // 14 atau 14.5

/// Rincian daur ulang per kategori, dalam satuan asli (kg, minyak dalam liter).
final rincianDaur = ValueNotifier<Map<String, double>>({});

/// Perkiraan kg CO₂ yang dicegah per 1 kg sampah didaur ulang. ANGKA CONTOH: ganti dengan sumber resmi.
const faktorCo2 = {
  'Plastik': 1.5,
  'Kertas & Kardus': 0.9,
  'Logam': 2.0,
  'Kaca': 0.3,
  'E-Waste': 2.0,
  'Minyak Jelantah': 2.5,
};

double hitungCo2(Map<String, double> m) => m.entries.fold(
      0.0,
      (s, e) => s + keKg(e.value, e.key == 'Minyak Jelantah' ? 'liter' : 'kg') * (faktorCo2[e.key] ?? 0.4),
    );

/// Samakan nama jenis sampah dari setor dan pesanan ke satu kategori.
String kategoriDaur(String nama) {
  final n = nama.toLowerCase();
  if (n.contains('minyak')) return 'Minyak Jelantah';
  if (n.contains('plastik')) return 'Plastik';
  if (n.contains('kardus') || n.contains('kertas')) return 'Kertas & Kardus';
  if (n.contains('logam') || n.contains('besi') || n.contains('kaleng')) return 'Logam';
  if (n.contains('kaca')) return 'Kaca';
  if (n.contains('e-waste')) return 'E-Waste';
  return nama;
}

/// Satu catatan daur ulang, untuk lembar detail per kategori.
class CatatanDaur {
  final String kategori, sumber;
  final double jumlah;
  final DateTime waktu;
  const CatatanDaur(this.kategori, this.jumlah, this.sumber, this.waktu);
}

final logDaur = ValueNotifier<List<CatatanDaur>>([]);

String satuanDaur(String kategori) => kategori == 'Minyak Jelantah' ? 'L' : 'kg';

void catatDaur(String nama, double jumlah, [String sumber = '']) {
  final k = kategoriDaur(nama);
  rincianDaur.value = {...rincianDaur.value, k: (rincianDaur.value[k] ?? 0) + jumlah};
  logDaur.value = [CatatanDaur(k, jumlah, sumber, DateTime.now()), ...logDaur.value];
}

void detailDaur(BuildContext context, String kategori) => _sheet(context, (_) => _DetailDaurSheet(kategori));
/// Minyak jelantah dihitung per liter. Untuk statistik kg, dikonversi (±0,92 kg per liter).
const kgPerLiter = 1.0;
double keKg(double jumlah, String unit) => unit == 'liter' ? jumlah * kgPerLiter : jumlah;

/// Lokasi favorit (disimpan lewat ikon bookmark). Awalnya 3 lokasi, sesuai teks "3 Bank Sampah langganan" di desain.
final favorit = ValueNotifier<Set<String>>({..._favoritAwal});

void toggleFavorit(BuildContext context, Lokasi l) {
  final s = {...favorit.value};
  final tambah = s.add(l.nama);
  if (!tambah) s.remove(l.nama);
  favorit.value = s;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      duration: const Duration(seconds: 2),
      content: Text(tambah ? '${l.nama} disimpan ke favorit' : '${l.nama} dihapus dari favorit'),
    ));
}

/// ---------- Pesanan penjemputan ----------
class PesananItem {
  final String nama, unit;
  final int qty, subtotal;
  const PesananItem(this.nama, this.qty, this.unit, this.subtotal);
}

class Pesanan {
  final String kode, label, alamat, catatan, tanggal, slot;
  final DateTime dibuat;
  final List<PesananItem> items;
  final int total;
  int status; // 0 menunggu, 1 mitra dalam perjalanan, 2 selesai, 3 dibatalkan

  Pesanan({
    required this.kode,
    required this.label,
    required this.alamat,
    required this.catatan,
    required this.tanggal,
    required this.slot,
    required this.items,
    required this.total,
    DateTime? dibuat,
    this.status = 0,
  }) : dibuat = dibuat ?? DateTime.now();

  double get kg => items.fold(0.0, (s, e) => s + keKg(e.qty.toDouble(), e.unit));
  int get poin => total ~/ 838;
}

final pesananList = ValueNotifier<List<Pesanan>>([]);

void tambahPesanan(Pesanan p) {
  pesananList.value = [p, ...pesananList.value];
  tambahNotif(Icons.receipt_long_outlined, 'Pesanan diterima', 'Pesanan ${p.kode} menunggu penjemputan');
}

/// Majukan status (simulasi). Saat selesai: hasil masuk Dompet Hijau, kg daur ulang bertambah.
void majuStatusPesanan(Pesanan p) {
  if (p.status >= 2) return;
  p.status++;
  if (p.status == 1) {
    tambahNotif(Icons.local_shipping_outlined, 'Mitra dalam perjalanan', 'Pesanan ${p.kode} sedang dijemput');
  }
  if (p.status == 2) {
    for (final e in p.items) {
      catatDaur(e.nama, e.qty.toDouble(), 'Penjemputan ${p.kode}');
    }    
    saldo.value += p.total;
    poinBumi.value += p.poin;
    kgTotal.value += p.kg;
    kgBulanIni.value += p.kg;
    kgTabungan.value += p.kg;
    riwayat.value = [('Penjemputan Truk Titik Daur', 'Setor ${p.kg} kg • ${p.kode}', p.total), ...riwayat.value];
    tambahNotif(Icons.monetization_on_outlined, 'Penjemputan selesai', '${rp(p.total)} masuk Dompet Hijau, +${p.poin} Poin Bumi (${p.kode})');
  }
  pesananList.value = [...pesananList.value];
}

void batalkanPesanan(Pesanan p) {
  if (p.status != 0) return;
  p.status = 3;
  tambahNotif(Icons.cancel_outlined, 'Pesanan dibatalkan', 'Pesanan ${p.kode} dibatalkan');
  pesananList.value = [...pesananList.value];
}

Pill statusPill(int s) => switch (s) {
      0 => const Pill('Menunggu Penjemputan', bg: kPeach, fg: Color(0xFF7A4100), icon: Icons.schedule),
      1 => const Pill('Mitra Dalam Perjalanan', bg: kBlue, fg: Color(0xFF1D3A6B), icon: Icons.local_shipping_outlined),
      2 => const Pill('Selesai', icon: Icons.check_circle_outline),
      _ => const Pill('Dibatalkan', bg: Color(0xFFFFE0E0), fg: Colors.red, icon: Icons.cancel_outlined),
    };

void detailPesanan(BuildContext context, Pesanan p) => _sheet(context, (_) => _DetailPesananSheet(p));

/// ---------- Poin Bumi & voucher ----------
final poinBumi = ValueNotifier<int>(_poinAwal);

String angka(int v) => v.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');

class Voucher {
  final String nama, ket;
  final int biaya;
  final IconData ikon;
  const Voucher(this.nama, this.ket, this.biaya, this.ikon);
}

const daftarVoucher = [
  Voucher('Pulsa 10rb', 'Pulsa Rp 10.000 untuk semua operator', 500, Icons.phone_android),
  Voucher('Token Listrik', 'Token PLN senilai Rp 20.000', 1500, Icons.bolt),
  Voucher('Kupon Sembako', 'Potongan belanja sembako Rp 15.000', 1000, Icons.shopping_basket_outlined),
  Voucher('Tote Bag', 'Tote bag Titik Daur, diambil di bank sampah', 800, Icons.shopping_bag_outlined),
];

class VoucherMilik {
  final String nama, kode;
  final int biaya;
  final IconData ikon;
  final DateTime waktu;
  const VoucherMilik(this.nama, this.kode, this.biaya, this.ikon, this.waktu);
}

final voucherSaya = ValueNotifier<List<VoucherMilik>>([]);

/// ---------- Laporan lokasi baru (dari layar Lapor) ----------
class Laporan {
  final String kode, nama, alamat, kategori, jam, hari, koordinat;
  final DateTime waktu;
  bool terverifikasi;
  Laporan({
    required this.kode,
    required this.nama,
    required this.alamat,
    required this.kategori,
    required this.jam,
    required this.hari,
    required this.koordinat,
    required this.waktu,
    this.terverifikasi = false,
  });
}

final laporanSaya = ValueNotifier<List<Laporan>>([]);

/// ---------- Sesi pengguna ----------
/// Kembalikan semua data ke kondisi awal supaya tidak ada sisa data pengguna sebelumnya
/// (saldo, poin, riwayat, pesanan, voucher, laporan, favorit, PIN, pengaturan, tab aktif).
/// Dipanggil di awal setiap sesi login baru.
void resetSemuaData() {
  rincianDaur.value = {};
  saldo.value = _saldoAwal;
  poinBumi.value = _poinAwal;
  kgTabungan.value = _kgTabunganAwal;
  kgTotal.value = _kgTotalAwal;
  kgBulanIni.value = _kgBulanIniAwal;
  namaPengguna.value = _namaAwal;
  fotoProfil.value = null;
  lokasiPengguna.value = _lokasiAwal;
  kontakPengguna.value = _kontakAwal;
  riwayat.value = _riwayatAwal();
  notifikasi.value = [];
  favorit.value = {..._favoritAwal};
  pesananList.value = [];
  voucherSaya.value = [];
  laporanSaya.value = [];
  logDaur.value = [];
  _pin = null;
  _notifWa = true;
  _notifEmail = true;
  navIndex.value = 0;
}

/// Keluar: kembali ke layar Login. Data dihapus lewat [resetSemuaData] saat login berikutnya.
void keluar(NavigatorState nav) => nav.pushReplacement(MaterialPageRoute(builder: (_) => const LoginScreen()));

Widget _barisPoin(String a, String b, {bool tebal = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(children: [
        Expanded(child: Text(a, style: TextStyle(color: tebal ? kInk : kMuted, fontWeight: tebal ? FontWeight.bold : FontWeight.normal))),
        Text(b, style: TextStyle(fontWeight: tebal ? FontWeight.w800 : FontWeight.w600, color: tebal ? kGreen : kInk)),
      ]),
    );

/// Tukar poin dengan voucher, lewat dialog konfirmasi.
Future<void> tukarVoucher(BuildContext context, Voucher v) async {
  final m = ScaffoldMessenger.of(context);
  if (poinBumi.value < v.biaya) {
    m.showSnackBar(SnackBar(content: Text('Poin belum cukup, kurang ${angka(v.biaya - poinBumi.value)} poin')));
    return;
  }
  final ya = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Tukar poin?'),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          IconBox(v.ikon, size: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(v.nama, style: _bold),
              Text(v.ket, style: const TextStyle(color: kMuted, fontSize: 12)),
            ]),
          ),
        ]),
        const SizedBox(height: 16),
        _barisPoin('Poin kamu sekarang', '${angka(poinBumi.value)} poin'),
        _barisPoin('Biaya voucher', '- ${angka(v.biaya)} poin'),
        const Divider(),
        _barisPoin('Sisa poin', '${angka(poinBumi.value - v.biaya)} poin', tebal: true),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(120, 44)),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Ya, Tukar'),
        ),
      ],
    ),
  );
  if (ya != true || poinBumi.value < v.biaya) return;
  poinBumi.value -= v.biaya;
  final kode = 'VC-${DateTime.now().millisecondsSinceEpoch % 900000 + 100000}';
  voucherSaya.value = [VoucherMilik(v.nama, kode, v.biaya, v.ikon, DateTime.now()), ...voucherSaya.value];
  tambahNotif(Icons.card_giftcard, 'Voucher berhasil ditukar', '${v.nama} ditukar dengan ${angka(v.biaya)} poin. Kode: $kode');
  m.showSnackBar(SnackBar(
    content: Text('${v.nama} berhasil ditukar! Kode: $kode'),
    action: SnackBarAction(label: 'Lihat', onPressed: () => voucherSayaSheet(context)),
  ));
}

void voucherSayaSheet(BuildContext context) {
  if (!context.mounted) return;
  _sheet(
    context,
    (_) => ValueListenableBuilder<List<VoucherMilik>>(
      valueListenable: voucherSaya,
      builder: (ctx, list, __) => ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * .7),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Padding(padding: EdgeInsets.fromLTRB(20, 0, 20, 8), child: Text('Voucher Saya', style: _judul)),
          if (list.isEmpty)
            const Padding(
              padding: EdgeInsets.all(28),
              child: Center(child: Text('Belum ada voucher.\nTukar Poin Bumi kamu dengan voucher di halaman Profil.', textAlign: TextAlign.center)),
            ),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: list.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final e = list[i];
                final jam = '${e.waktu.hour.toString().padLeft(2, '0')}:${e.waktu.minute.toString().padLeft(2, '0')}';
                return ListTile(
                  leading: IconBox(e.ikon, size: 44),
                  title: Text(e.nama, style: _bold),
                  subtitle: Text('Kode ${e.kode}\nDitukar pukul $jam • -${angka(e.biaya)} poin'),
                  isThreeLine: true,
                  trailing: IconButton(
                    tooltip: 'Salin kode',
                    icon: const Icon(Icons.copy, size: 20),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: e.kode));
                      ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('Kode ${e.kode} disalin')));
                    },
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
        ]),
      ),
    ),
  );
}

String? _pin; // null = PIN nonaktif
bool _notifWa = true, _notifEmail = true;
bool get pinAktif => _pin != null;

const _tarif = {'Plastik': 3500, 'Kertas': 2000, 'Kardus': 2500, 'Logam': 6000};
const _judul = TextStyle(fontSize: 20, fontWeight: FontWeight.bold);
const _bold = TextStyle(fontWeight: FontWeight.bold);

String rp(int v) => 'Rp ${v.abs().toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';

void _sheet(BuildContext context, WidgetBuilder builder) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    constraints: const BoxConstraints(maxWidth: 560),
    builder: builder,
  );
}

/// Minta PIN. Kembali true kalau PIN nonaktif atau PIN yang dimasukkan benar.
Future<bool> mintaPin(BuildContext context, {String judul = 'Masukkan PIN'}) async {
  if (_pin == null) return true;
  final c = TextEditingController();
  String? err;
  final ok = await showDialog<bool>(
    context: context,
    builder: (_) => StatefulBuilder(
      builder: (ctx, setS) => AlertDialog(
        title: Text(judul),
        content: TextField(
          controller: c,
          autofocus: true,
          obscureText: true,
          keyboardType: TextInputType.number,
          maxLength: 4,
          decoration: InputDecoration(hintText: '4 digit PIN', errorText: err, counterText: ''),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(88, 44)),
            onPressed: () {
              if (c.text == _pin) {
                Navigator.pop(ctx, true);
              } else {
                setS(() => err = 'PIN salah');
              }
            },
            child: const Text('OK'),
          ),
        ],
      ),
    ),
  );
  return ok ?? false;
}

/// Buat PIN baru (4 digit, diketik dua kali).
Future<bool> buatPin(BuildContext context) async {
  final a = TextEditingController();
  final b = TextEditingController();
  String? err;
  final ok = await showDialog<bool>(
    context: context,
    builder: (_) => StatefulBuilder(
      builder: (ctx, setS) => AlertDialog(
        title: const Text('Buat PIN'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
            controller: a,
            autofocus: true,
            obscureText: true,
            keyboardType: TextInputType.number,
            maxLength: 4,
            decoration: const InputDecoration(labelText: 'PIN baru (4 digit angka)', counterText: ''),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: b,
            obscureText: true,
            keyboardType: TextInputType.number,
            maxLength: 4,
            decoration: InputDecoration(labelText: 'Ulangi PIN', errorText: err, counterText: ''),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(110, 44)),
            onPressed: () {
              if (!RegExp(r'^\d{4}$').hasMatch(a.text)) {
                setS(() => err = 'PIN harus 4 digit angka');
              } else if (a.text != b.text) {
                setS(() => err = 'PIN tidak sama');
              } else {
                _pin = a.text;
                Navigator.pop(ctx, true);
              }
            },
            child: const Text('Simpan PIN'),
          ),
        ],
      ),
    ),
  );
  return ok ?? false;
}

/// Buka rute ke lokasi di Google Maps.
Future<void> bukaRute(BuildContext context, Lokasi l) async {
  final uri = Uri.https('www.google.com', '/maps/dir/', {'api': '1', 'destination': '${l.nama}, ${l.alamat}'});
  final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tidak bisa membuka Google Maps')));
  }
}

void setorSampah(BuildContext context, Lokasi l) => _sheet(context, (_) => _SetorSheet(l));

void tarikSaldo(BuildContext context, {String tujuan = 'GoPay'}) => _sheet(context, (_) => _TarikSheet(saldo, tujuan));

void donasi(BuildContext context) => _sheet(context, (_) => _DonasiSheet(saldo));

void tampilRiwayat(BuildContext context) => _sheet(context, (_) => const _RiwayatSheet());

void tampilNotifikasi(BuildContext context) => _sheet(context, (_) => const _NotifSheet());

void pengaturanAkun(BuildContext context) => _sheet(context, (_) => const _PengaturanSheet());

void editProfil(BuildContext context) => _sheet(context, (_) => const _EditProfilSheet());

/// Pilih sumber foto profil: kamera, galeri, atau hapus foto.
void gantiFotoProfil(BuildContext context) => _sheet(context, (_) => const _FotoProfilSheet());

Future<void> _ambilFoto(BuildContext ctx, ImageSource src) async {
  final m = ScaffoldMessenger.of(ctx);
  Navigator.pop(ctx); // tutup lembar pilihan sumber
  try {
    final f = await ImagePicker().pickImage(source: src, maxWidth: 800, maxHeight: 800, imageQuality: 85);
    if (f == null) return;
    final n = f.name.toLowerCase();
    if (src == ImageSource.gallery && !(n.endsWith('.jpg') || n.endsWith('.jpeg') || n.endsWith('.png'))) {
      m.showSnackBar(const SnackBar(content: Text('Format foto harus JPG atau PNG')));
      return;
    }
    final bytes = await f.readAsBytes();
    if (bytes.length > 5 * 1024 * 1024) {
      m.showSnackBar(const SnackBar(content: Text('Ukuran foto maksimal 5 MB')));
      return;
    }
    fotoProfil.value = bytes;
    m.showSnackBar(const SnackBar(content: Text('Foto profil diperbarui')));
  } catch (_) {
    m.showSnackBar(SnackBar(
      content: Text(src == ImageSource.camera
          ? 'Kamera tidak bisa dibuka. Pastikan izin kamera diberikan, atau pilih dari galeri.'
          : 'Foto tidak bisa dibuka. Coba pilih foto lain.'),
    ));
  }
}

class _FotoProfilSheet extends StatelessWidget {
  const _FotoProfilSheet();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Foto Profil', style: _judul),
          const SizedBox(height: 8),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const IconBox(Icons.photo_camera_outlined, size: 44),
            title: const Text('Ambil foto', style: _bold),
            subtitle: const Text('Buka kamera'),
            onTap: () => _ambilFoto(context, ImageSource.camera),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const IconBox(Icons.photo_library_outlined, size: 44),
            title: const Text('Pilih dari galeri', style: _bold),
            subtitle: const Text('JPG atau PNG, maksimal 5 MB'),
            onTap: () => _ambilFoto(context, ImageSource.gallery),
          ),
          ValueListenableBuilder<Uint8List?>(
            valueListenable: fotoProfil,
            builder: (ctx, f, __) => f == null
                ? const SizedBox.shrink()
                : ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(radius: 22, backgroundColor: Color(0xFFFFE0E0), child: Icon(Icons.delete_outline, color: Colors.red)),
                    title: const Text('Hapus foto', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
                    onTap: () {
                      fotoProfil.value = null;
                      Navigator.pop(ctx);
                    },
                  ),
          ),
        ]),
      );
}

void lokasiTersimpan(BuildContext context) {
  final nav = Navigator.of(context);
  _sheet(
    context,
    (ctx) => ValueListenableBuilder<Set<String>>(
      valueListenable: favorit,
      builder: (_, set, __) {
        final data = kLokasi.where((l) => set.contains(l.nama)).toList();
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Lokasi Tersimpan', style: _judul),
            const SizedBox(height: 8),
            if (data.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: Text('Belum ada lokasi favorit.\nTekan ikon bookmark di kartu lokasi untuk menyimpan.', textAlign: TextAlign.center)),
              ),
            for (final l in data)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: FotoBox(l.foto, size: 48),
                title: Text(l.nama, style: _bold),
                subtitle: Text('${l.km} km • Buka ${l.jam}'),
                trailing: IconButton(
                  tooltip: 'Hapus dari favorit',
                  icon: const Icon(Icons.bookmark, color: kGreen),
                  onPressed: () => toggleFavorit(ctx, l),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  nav.push(MaterialPageRoute(builder: (_) => DetailScreen(lokasi: l)));
                },
              ),
          ]),
        );
      },
    ),
  );
}

void sertifikat(BuildContext context) {
  final m = ScaffoldMessenger.of(context);
  _sheet(
    context,
    (ctx) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: kMint, borderRadius: BorderRadius.circular(20), border: Border.all(color: kGreen, width: 2)),
          child: Column(children: [
            const Icon(Icons.workspace_premium, size: 56, color: kGreen),
            const SizedBox(height: 8),
            const Text('Sertifikat Kontribusi Lingkungan', textAlign: TextAlign.center, style: _judul),
            const SizedBox(height: 8),
            const Text('Diberikan kepada'),
            Text(namaPengguna.value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: kGreen)),
            const SizedBox(height: 8),
            Text('atas kontribusi mendaur ulang ${kgText(kgTotal.value)} kg sampah', textAlign: TextAlign.center),
          ]),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: () {
            Navigator.pop(ctx);
            m.showSnackBar(const SnackBar(content: Text('Sertifikat PDF diunduh (simulasi)')));
          },
          icon: const Icon(Icons.download),
          label: const Text('Unduh PDF'),
        ),
      ]),
    ),
  );
}

void pusatBantuan(BuildContext context) => _sheet(
      context,
      (ctx) => ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * .75),
        child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), children: [
          const Text('Pusat Bantuan & Edukasi', style: _judul),
          const SizedBox(height: 12),
          const Text('Katalog harga pilah', style: _bold),
          for (final e in _tarif.entries)
            ListTile(dense: true, contentPadding: EdgeInsets.zero, title: Text(e.key), trailing: Text('${rp(e.value)} / kg', style: _bold)),
          const Divider(),
          const ExpansionTile(
            title: Text('Cara membuat kompos'),
            childrenPadding: EdgeInsets.all(12),
            children: [Text('Kumpulkan sisa sayur dan daun, potong kecil, campur dengan tanah, simpan di wadah berlubang, aduk tiap beberapa hari. Kompos siap dalam 4 sampai 8 minggu.')],
          ),
          const ExpansionTile(
            title: Text('Cara memilah sampah'),
            childrenPadding: EdgeInsets.all(12),
            children: [Text('Pisahkan sampah organik, plastik, kertas, logam, kaca, dan elektronik. Bilas wadah bekas dan keringkan sebelum disetor.')],
          ),
          const ExpansionTile(
            title: Text('Bagaimana cara menarik saldo?'),
            childrenPadding: EdgeInsets.all(12),
            children: [Text('Buka Beranda atau Profil, tekan Tarik Saldo, pilih tujuan (GoPay, OVO, atau Transfer Bank), isi nominal minimal Rp 10.000, lalu konfirmasi.')],
          ),
        ]),
      ),
    );

/// Kartu akun yang muncul saat ikon profil di pojok kanan atas ditekan.
void tampilAkunKartu(BuildContext context) {
  final nav = Navigator.of(context);
  final atas = MediaQuery.of(context).padding.top + kToolbarHeight;

  Widget baris(IconData i, String label, Widget isi) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(i, size: 20, color: kGreen),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: const TextStyle(color: kMuted, fontSize: 12)),
              isi,
            ]),
          ),
        ]),
      );

  showDialog<void>(
    context: context,
    barrierColor: Colors.black26,
    builder: (ctx) => Align(
      alignment: Alignment.topRight,
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, atas, 16, 0),
        child: Material(
          color: Colors.white,
          elevation: 8,
          borderRadius: BorderRadius.circular(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 340),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  AvatarFoto(radius: 28),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      ValueListenableBuilder<String>(
                        valueListenable: namaPengguna,
                        builder: (_, n, __) => Text(n, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                      ),
                      const SizedBox(height: 4),
                      const Pill('Akun Terverifikasi', icon: Icons.verified_outlined),
                    ]),
                  ),
                  IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close, size: 20)),
                ]),
                const Divider(height: 24),
                ValueListenableBuilder<String>(
                  valueListenable: kontakPengguna,
                  builder: (_, k, __) => baris(
                    k.contains('@') ? Icons.email_outlined : Icons.phone_outlined,
                    k.contains('@') ? 'Email' : 'Nomor WhatsApp',
                    Text(k, style: _bold),
                  ),
                ),
                ValueListenableBuilder<String>(
                  valueListenable: lokasiPengguna,
                  builder: (_, l, __) => baris(Icons.place_outlined, 'Lokasi', Text(l, style: _bold)),
                ),
                ValueListenableBuilder<int>(
                  valueListenable: saldo,
                  builder: (_, v, __) => baris(Icons.savings_outlined, 'Saldo (Dompet Hijau)', Text(rp(v), style: _bold)),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    navIndex.value = 3; // tab Profil
                  },
                  icon: const Icon(Icons.person_outline),
                  label: const Text('Lihat Profil'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    keluar(nav);
                  },
                  icon: const Icon(Icons.logout, color: Colors.red),
                  label: const Text('Keluar', style: TextStyle(color: Colors.red)),
                ),
              ]),
            ),
          ),
        ),
      ),
    ),
  );
}

class _SetorSheet extends StatefulWidget {
  final Lokasi l;
  const _SetorSheet(this.l);
  @override
  State<_SetorSheet> createState() => _SetorSheetState();
}

class _SetorSheetState extends State<_SetorSheet> {
  late final List<Tarif> _opsi = _hitungOpsi();
  // jenis terpilih -> jumlah (null = isian belum valid)
  late final Map<Tarif, double?> _pilih = {_opsi.first: 1};

  List<Tarif> _hitungOpsi() {
    final d = kategoriDiterima(widget.l);
    return d.isEmpty ? [kTarif.first] : d;
  }

  int _subtotal(Tarif t, double? j) => j == null ? 0 : (t.harga * j).round();
  int get _total => _pilih.entries.fold(0, (s, e) => s + _subtotal(e.key, e.value));
  double get _beratKg => _pilih.entries.fold(0.0, (s, e) => s + keKg(e.value ?? 0, e.key.unit));
  bool get _valid => _pilih.isNotEmpty && _pilih.values.every((v) => v != null);

  void _konfirmasi() {
    if (!_valid) return;
    final total = _total;
    final poin = total ~/ 838;
    final levelLama = infoLevel(kgTotal.value).no;
    final kode = 'ST-${DateTime.now().millisecondsSinceEpoch % 90000 + 10000}';
    var kg = 0.0; // total berat (minyak jelantah dikonversi dari liter)
    final baru = <(String, String, int)>[];
    final rincian = <(String, String, int)>[];
    for (final e in _pilih.entries) {
      final t = e.key, jumlah = e.value!;
      final sub = _subtotal(t, jumlah);
      kg += keKg(jumlah, t.unit);
      catatDaur(t.nama, jumlah, widget.l.nama);
      baru.add((widget.l.nama, 'Setor ${kgRingkas(jumlah)} ${t.unit} ${t.nama}', sub));
      rincian.add((t.nama, '${kgRingkas(jumlah)} ${t.unit}', sub));
    }
    saldo.value += total;
    poinBumi.value += poin;
    kgTabungan.value += kg;
    kgTotal.value += kg;
    kgBulanIni.value += kg;
    riwayat.value = [...baru.reversed, ...riwayat.value];
    tambahNotif(Icons.check_circle_outline, 'Setoran berhasil', 'Setor di ${widget.l.nama}, saldo bertambah ${rp(total)}');
    final lv = infoLevel(kgTotal.value);
    final naik = lv.no > levelLama;
    if (naik) tambahNotif(Icons.workspace_premium_outlined, 'Naik level!', 'Kamu naik ke Level ${lv.no} (${lv.nama})');

    final nav = Navigator.of(context);
    final namaLokasi = widget.l.nama;
    final saldoBaru = saldo.value;
    nav.pop(); // tutup sheet, lalu tampilkan bukti setoran
    showDialog<void>(
      context: nav.context,
      builder: (ctx) => AlertDialog(
        icon: const CircleAvatar(radius: 28, backgroundColor: kMint, child: Icon(Icons.check_circle, size: 36, color: kGreen)),
        title: const Text('Setoran Berhasil', textAlign: TextAlign.center),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Center(child: Pill('Kode $kode', bg: kField, fg: kInk, icon: Icons.confirmation_number_outlined)),
            const SizedBox(height: 4),
            Center(child: Text(namaLokasi, textAlign: TextAlign.center, style: const TextStyle(color: kMuted, fontSize: 12))),
            const SizedBox(height: 12),
            for (final r in rincian) _barisPoin('${r.$1} (${r.$2})', rp(r.$3)),
            const Divider(),
            _barisPoin('Total diterima', rp(total), tebal: true),
            _barisPoin('Poin Bumi', '+$poin'),
            _barisPoin('Terdaur', '+${kgRingkas(kg)} kg'),
            _barisPoin('Saldo sekarang', rp(saldoBaru)),
            if (naik) ...[
              const SizedBox(height: 8),
              Panel(color: kMint, child: Text('Selamat! Naik ke Level ${lv.no} (${lv.nama})', style: _bold)),
            ],
          ]),
        ),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(120, 44)),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Selesai'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.l;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Setor Sampah', style: _judul),
        const SizedBox(height: 12),
        Row(children: [
          FotoBox(l.foto, size: 56),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l.nama, style: _bold),
              Text(l.alamat, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kMuted, fontSize: 12)),
              Text('Buka ${l.jam} • ${l.km} km', style: const TextStyle(fontSize: 12)),
            ]),
          ),
        ]),
        const SizedBox(height: 12),
        const Panel(
          color: kField,
          child: Row(children: [
            Icon(Icons.scale_outlined, color: kGreen),
            SizedBox(width: 12),
            Expanded(child: Text('Petugas akan menimbang sampahmu. Isi berat sesuai hasil timbangan.', style: TextStyle(fontSize: 13))),
          ]),
        ),
        const SizedBox(height: 16),
        const Text('Jenis sampah (boleh pilih lebih dari satu)', style: _bold),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final t in _opsi)
            FilterChip(
              label: Text('${t.nama} • ${rp(t.harga)}/${t.unit}'),
              selected: _pilih.containsKey(t),
              selectedColor: kMint,
              onSelected: (on) => setState(() {
                if (on) {
                  _pilih[t] = 1;
                } else {
                  _pilih.remove(t);
                }
              }),
            ),
        ]),
        const SizedBox(height: 16),
        if (_pilih.isEmpty)
          const Text('Pilih minimal satu jenis sampah', style: TextStyle(color: kMuted))
        else ...[
          const Text('Berat hasil timbangan (ketik angka atau pakai tombol + / -)', style: _bold),
          for (final e in _pilih.entries) ...[
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: Text(e.key.nama, style: _bold)),
              QtyInput(
                key: ValueKey(e.key.nama),
                value: e.value,
                unit: e.key.unit,
                min: 0.5,
                max: 500,
                desimal: true,
                onChanged: (v) => setState(() => _pilih[e.key] = v),
              ),
            ]),
            Align(
              alignment: Alignment.centerRight,
              child: Text('Subtotal ${rp(_subtotal(e.key, e.value))}', style: const TextStyle(color: kMuted, fontSize: 12)),
            ),
          ],
        ],
        const SizedBox(height: 12),
        Panel(
          color: kMint,
          child: Column(children: [
            _barisPoin('Total berat', '±${kgRingkas(_beratKg)} kg'),
            _barisPoin('Poin Bumi', '+${_total ~/ 838}'),
            _barisPoin('Saldo setelah setor', rp(saldo.value + _total)),
            const Divider(),
            _barisPoin('Estimasi diterima', rp(_total), tebal: true),
          ]),
        ),
        const SizedBox(height: 16),
        FilledButton(onPressed: _valid ? _konfirmasi : null, child: const Text('Konfirmasi Setor')),
        const SizedBox(height: 4),
        Center(
          child: TextButton(
            onPressed: () {
              Navigator.of(context).popUntil((r) => r.isFirst); // tutup sheet dan halaman detail
              navIndex.value = 2; // tab Pesanan
            },
            child: const Text('Sampah terlalu banyak? Pesan penjemputan', style: TextStyle(color: kGreen, fontWeight: FontWeight.bold)),
          ),
        ),
      ]),
    );
  }
}

class _TarikSheet extends StatefulWidget {
  final ValueNotifier<int> sumber;
  final String tujuan;
  const _TarikSheet(this.sumber, this.tujuan);
  @override
  State<_TarikSheet> createState() => _TarikSheetState();
}

class _TarikSheetState extends State<_TarikSheet> {
  static const _ewallet = ['GoPay', 'OVO', 'DANA', 'ShopeePay'];
  static const _bankList = ['BCA', 'BRI', 'Mandiri', 'BNI', 'BSI', 'CIMB Niaga', 'Permata'];
  static const _biayaBank = 2500; // simulasi biaya admin transfer bank, ubah ke 0 kalau tidak diinginkan

  final _nominal = TextEditingController(text: '50000');
  final _nomor = TextEditingController();
  final _penerima = TextEditingController();
  late String _jenis = widget.tujuan == 'Transfer Bank' ? 'Transfer Bank' : 'E-Wallet';
  late String _tujuan = widget.tujuan == 'Transfer Bank'
      ? _bankList.first
      : (_ewallet.contains(widget.tujuan) ? widget.tujuan : _ewallet.first);
  bool _orangLain = false;
  String? _errNominal, _errNomor, _errPenerima;

  bool get _bank => _jenis == 'Transfer Bank';
  int get _biaya => _bank ? _biayaBank : 0;
  int get _n => int.tryParse(_nominal.text.trim()) ?? 0;

  @override
  void initState() {
    super.initState();
    _isiNomorAwal();
  }

  @override
  void dispose() {
    _nominal.dispose();
    _nomor.dispose();
    _penerima.dispose();
    super.dispose();
  }

  /// Nomor e-wallet diisi otomatis dari nomor akun kalau untuk diri sendiri.
  void _isiNomorAwal() {
    final k = kontakPengguna.value.replaceAll(RegExp(r'[\s\-]'), '');
    _nomor.text = (!_bank && !_orangLain && RegExp(r'^08\d{8,11}$').hasMatch(k)) ? k : '';
  }

  void _gantiJenis(String j) => setState(() {
        _jenis = j;
        _tujuan = _bank ? _bankList.first : _ewallet.first;
        _errNomor = null;
        _isiNomorAwal();
      });

  void _setOrangLain(bool v) => setState(() {
        _orangLain = v;
        _errNomor = _errPenerima = null;
        _isiNomorAwal();
      });

  Future<void> _tarik() async {
    final n = _n;
    final nomor = _nomor.text.trim();
    final nama = _penerima.text.trim();
    final biaya = _biaya;

    String? eNominal, eNomor, ePenerima;
    if (n < 10000) {
      eNominal = 'Minimal penarikan Rp 10.000';
    } else if (n + biaya > widget.sumber.value) {
      eNominal = 'Saldo tidak cukup${biaya > 0 ? ' (termasuk biaya admin ${rp(biaya)})' : ''}';
    }
    if (_bank) {
      if (!RegExp(r'^\d{8,16}$').hasMatch(nomor)) eNomor = 'Nomor rekening harus 8 sampai 16 digit angka';
    } else {
      if (!RegExp(r'^08\d{8,11}$').hasMatch(nomor)) eNomor = 'Nomor HP diawali 08 (10 sampai 13 digit)';
    }
    if (_orangLain && nama.length < 3) ePenerima = 'Nama penerima minimal 3 karakter';

    setState(() {
      _errNominal = eNominal;
      _errNomor = eNomor;
      _errPenerima = ePenerima;
    });
    if (eNominal != null || eNomor != null || ePenerima != null) return;

    final total = n + biaya;
    final penerima = _orangLain ? nama : namaPengguna.value;

    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.help_outline, color: kGreen, size: 36),
        title: const Text('Apakah Anda yakin?'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
            _orangLain
                ? 'Saldo akan ditransfer ke orang lain. Pastikan data penerima sudah benar, karena transfer tidak bisa dibatalkan.'
                : 'Pastikan data tujuan sudah benar, karena transfer tidak bisa dibatalkan.',
            style: const TextStyle(color: kMuted),
          ),
          const SizedBox(height: 12),
          _barisPoin('Tujuan', _tujuan),
          _barisPoin(_bank ? 'No. rekening' : 'No. HP', nomor),
          _barisPoin('Penerima', penerima),
          _barisPoin('Jumlah', rp(n)),
          _barisPoin('Biaya admin', biaya == 0 ? 'Gratis' : rp(biaya)),
          const Divider(),
          _barisPoin('Total dipotong', rp(total), tebal: true),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Periksa Lagi')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(140, 44)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Ya, Transfer'),
          ),
        ],
      ),
    );
    if (yakin != true || !mounted) return;

    if (!await mintaPin(context, judul: 'Masukkan PIN untuk tarik saldo')) return;
    if (!mounted) return;
    final mask = '••••${nomor.substring(nomor.length - 4)}';
    widget.sumber.value -= total;
    riwayat.value = [('Tarik Saldo ke $_tujuan', 'Diproses • $penerima ($mask)', -total), ...riwayat.value];
    tambahNotif(Icons.payments_outlined, 'Penarikan diproses', 'Tarik saldo ${rp(n)} ke $_tujuan a.n. $penerima sedang diproses');
    final m = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    m.showSnackBar(SnackBar(content: Text('Penarikan ${rp(n)} ke $_tujuan a.n. $penerima diproses')));
  }

  @override
  Widget build(BuildContext context) {
    final sisa = widget.sumber.value - _n - _biaya;
    final nomor = _nomor.text.trim();
    var penerima = _orangLain ? (_penerima.text.trim().isEmpty ? '-' : _penerima.text.trim()) : namaPengguna.value;
    if (penerima.length > 22) penerima = '${penerima.substring(0, 22)}…';

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Tarik Saldo', style: _judul),
        Text('Saldo tersedia ${rp(widget.sumber.value)}', style: const TextStyle(color: kMuted)),
        const SizedBox(height: 16),
        const Text('Untuk siapa?', style: _bold),
        const SizedBox(height: 8),
        Wrap(spacing: 8, children: [
          ChoiceChip(label: const Text('Rekening Sendiri'), selected: !_orangLain, selectedColor: kMint, onSelected: (_) => _setOrangLain(false)),
          ChoiceChip(label: const Text('Rekening Orang Lain'), selected: _orangLain, selectedColor: kMint, onSelected: (_) => _setOrangLain(true)),
        ]),
        const SizedBox(height: 16),
        const Text('Tujuan penarikan', style: _bold),
        const SizedBox(height: 8),
        Wrap(spacing: 8, children: [
          for (final j in ['E-Wallet', 'Transfer Bank'])
            ChoiceChip(label: Text(j), selected: _jenis == j, selectedColor: kMint, onSelected: (_) => _gantiJenis(j)),
        ]),
        const SizedBox(height: 12),
        Text(_bank ? 'Pilih bank' : 'Pilih e-wallet', style: _bold),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final t in (_bank ? _bankList : _ewallet))
            ChoiceChip(label: Text(t), selected: _tujuan == t, selectedColor: kMint, onSelected: (_) => setState(() => _tujuan = t)),
        ]),
        if (_orangLain) ...[
          const SizedBox(height: 16),
          TextField(
            controller: _penerima,
            textCapitalization: TextCapitalization.words,
            onChanged: (_) => setState(() => _errPenerima = null),
            decoration: InputDecoration(
              labelText: _bank ? 'Nama pemilik rekening' : 'Nama penerima',
              prefixIcon: const Icon(Icons.person_outline),
              errorText: _errPenerima,
            ),
          ),
        ],
        const SizedBox(height: 16),
        TextField(
          controller: _nomor,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(16)],
          onChanged: (_) => setState(() => _errNomor = null),
          decoration: InputDecoration(
            labelText: _bank ? 'Nomor rekening $_tujuan' : 'Nomor HP $_tujuan',
            prefixIcon: Icon(_bank ? Icons.account_balance_outlined : Icons.phone_android),
            helperText: _bank ? '8 sampai 16 digit angka' : 'Diawali 08 (10 sampai 13 digit)',
            errorText: _errNomor,
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _nominal,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(9)],
          onChanged: (_) => setState(() => _errNominal = null),
          decoration: InputDecoration(labelText: 'Nominal', prefixText: 'Rp ', errorText: _errNominal),
        ),
        const SizedBox(height: 8),
        Wrap(spacing: 8, children: [
          for (final n in [20000, 50000, 100000])
            ActionChip(label: Text(rp(n)), onPressed: () => setState(() { _nominal.text = '$n'; _errNominal = null; })),
        ]),
        const SizedBox(height: 16),
        Panel(
          color: kField,
          child: Column(children: [
            const Align(alignment: Alignment.centerLeft, child: Text('Rincian penarikan', style: _bold)),
            const SizedBox(height: 6),
            _barisPoin('Tujuan', '$_tujuan${nomor.length >= 4 ? ' ••••${nomor.substring(nomor.length - 4)}' : ''}'),
            _barisPoin('Penerima', penerima),
            _barisPoin('Jumlah penarikan', rp(_n)),
            _barisPoin('Biaya admin', _biaya == 0 ? 'Gratis' : rp(_biaya)),
            const Divider(),
            _barisPoin('Total dipotong dari saldo', rp(_n + _biaya), tebal: true),
            _barisPoin('Sisa saldo', sisa >= 0 ? rp(sisa) : 'Tidak cukup'),
          ]),
        ),
        const SizedBox(height: 16),
        FilledButton(onPressed: _tarik, child: const Text('Tarik Saldo')),
      ]),
    );
  }
}

class _DetailDaurSheet extends StatelessWidget {
  final String kategori;
  const _DetailDaurSheet(this.kategori);

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<List<CatatanDaur>>(
        valueListenable: logDaur,
        builder: (ctx, semua, __) {
          final list = semua.where((e) => e.kategori == kategori).toList();
          final sat = satuanDaur(kategori);
          final total = list.fold(0.0, (s, e) => s + e.jumlah);
          String jam(DateTime d) =>
              '${d.day}/${d.month} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
          return ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * .7),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 12), child: Text('Rincian $kategori', style: _judul)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Panel(
                  color: kMint,
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('Total didaur ulang', style: TextStyle(fontSize: 12)),
                        Text('${kgRingkas(total)} $sat', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: kGreen)),
                      ]),
                    ),
                    Pill('${list.length} setoran', bg: Colors.white, fg: kInk),
                  ]),
                ),
              ),
              if (list.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(28),
                  child: Center(child: Text('Belum ada setoran untuk kategori ini.', style: TextStyle(color: kMuted))),
                ),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final e = list[i];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('${kgRingkas(e.jumlah)} $sat', style: _bold),
                      subtitle: Text(e.sumber.isEmpty ? '-' : e.sumber),
                      trailing: Text(jam(e.waktu), style: const TextStyle(color: kMuted, fontSize: 12)),
                    );
                  },
                ),
              ),
            ]),
          );
        },
      );
}

class _DonasiSheet extends StatefulWidget {
  final ValueNotifier<int> sumber;
  const _DonasiSheet(this.sumber);
  @override
  State<_DonasiSheet> createState() => _DonasiSheetState();
}

class _DonasiSheetState extends State<_DonasiSheet> {
  static const _opsi = [('Bibit Pohon', 10000), ('Bibit Mangrove', 20000), ('Bersih Sungai', 50000)];
  int _i = 0;
  String? _error;

  Future<void> _kirim() async {
    final o = _opsi[_i];
    if (widget.sumber.value < o.$2) {
      setState(() => _error = 'Saldo tidak cukup');
      return;
    }
    if (!await mintaPin(context, judul: 'Masukkan PIN untuk donasi')) return;
    if (!mounted) return;
    widget.sumber.value -= o.$2;
    riwayat.value = [('Donasi ${o.$1}', 'Terima kasih sudah peduli', -o.$2), ...riwayat.value];
    tambahNotif(Icons.volunteer_activism_outlined, 'Donasi terkirim', 'Donasi ${rp(o.$2)} untuk ${o.$1}. Terima kasih sudah peduli!');
    final m = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    m.showSnackBar(SnackBar(content: Text('Donasi ${rp(o.$2)} untuk ${o.$1} terkirim')));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Donasikan Saldo', style: _judul),
        Text('Saldo tersedia ${rp(widget.sumber.value)}', style: const TextStyle(color: kMuted)),
        const SizedBox(height: 16),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (var k = 0; k < _opsi.length; k++)
            ChoiceChip(
              label: Text('${_opsi[k].$1} • ${rp(_opsi[k].$2)}'),
              selected: _i == k,
              selectedColor: kMint,
              onSelected: (_) => setState(() { _i = k; _error = null; }),
            ),
        ]),
        if (_error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_error!, style: const TextStyle(color: Colors.red))),
        const SizedBox(height: 16),
        FilledButton(onPressed: _kirim, child: const Text('Donasikan')),
      ]),
    );
  }
}

class _RiwayatSheet extends StatelessWidget {
  const _RiwayatSheet();

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<List<(String, String, int)>>(
        valueListenable: riwayat,
        builder: (_, list, __) => ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * .7),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Padding(padding: EdgeInsets.fromLTRB(20, 0, 20, 8), child: Text('Riwayat Transaksi', style: _judul)),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: list.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (_, i) {
                  final e = list[i];
                  final masuk = e.$3 >= 0;
                  return ListTile(
                    leading: CircleAvatar(backgroundColor: masuk ? kMint : kBlue, child: Icon(masuk ? Icons.south_west : Icons.north_east, color: kGreen)),
                    title: Text(e.$1, style: _bold),
                    subtitle: Text(e.$2),
                    trailing: Text('${masuk ? '+' : '-'}${rp(e.$3)}', style: TextStyle(fontWeight: FontWeight.w800, color: masuk ? kGreen : Colors.red)),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
          ]),
        ),
      );
}

class _NotifSheet extends StatelessWidget {
  const _NotifSheet();

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<List<(IconData, String, String, DateTime)>>(
        valueListenable: notifikasi,
        builder: (ctx, list, __) => ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * .7),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Padding(padding: EdgeInsets.fromLTRB(20, 0, 20, 8), child: Text('Notifikasi', style: _judul)),
            if (list.isEmpty)
              const Padding(
                padding: EdgeInsets.all(28),
                child: Center(child: Text('Belum ada notifikasi.', style: TextStyle(color: kMuted))),
              ),
            Flexible(
              child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), children: [
                for (final n in list)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(backgroundColor: kMint, child: Icon(n.$1, color: kGreen)),
                    title: Text(n.$2, style: _bold),
                    subtitle: Text(n.$3),
                    trailing: Text(_waktuNotif(n.$4), style: const TextStyle(color: kMuted, fontSize: 11)),
                  ),
              ]),
            ),
          ]),
        ),
      );
}

class _PengaturanSheet extends StatefulWidget {
  const _PengaturanSheet();
  @override
  State<_PengaturanSheet> createState() => _PengaturanSheetState();
}

class _PengaturanSheetState extends State<_PengaturanSheet> {
  Future<void> _gantiPin(bool nyala) async {
    final m = ScaffoldMessenger.of(context);
    if (nyala) {
      final ok = await buatPin(context);
      if (!mounted) return;
      setState(() {});
      if (ok) m.showSnackBar(const SnackBar(content: Text('PIN aktif. PIN diminta saat tarik saldo dan donasi')));
    } else {
      final ok = await mintaPin(context, judul: 'Masukkan PIN untuk menonaktifkan');
      if (!mounted) return;
      if (ok) {
        _pin = null;
        setState(() {});
        m.showSnackBar(const SnackBar(content: Text('PIN dinonaktifkan')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Pengaturan Akun', style: _judul),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Notifikasi WhatsApp'),
          subtitle: const Text('Info setoran dan penjemputan'),
          value: _notifWa,
          onChanged: (v) => setState(() => _notifWa = v),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Notifikasi Email'),
          value: _notifEmail,
          onChanged: (v) => setState(() => _notifEmail = v),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Keamanan PIN'),
          subtitle: Text(pinAktif ? 'Aktif: PIN diminta saat tarik saldo dan donasi' : 'Minta PIN saat tarik saldo dan donasi'),
          value: pinAktif,
          onChanged: _gantiPin,
        ),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: () {
            final m = ScaffoldMessenger.of(context);
            Navigator.pop(context);
            m.showSnackBar(const SnackBar(content: Text('Pengaturan disimpan')));
          },
          child: const Text('Simpan'),
        ),
      ]),
    );
  }
}

class _EditProfilSheet extends StatefulWidget {
  const _EditProfilSheet();
  @override
  State<_EditProfilSheet> createState() => _EditProfilSheetState();
}

class _EditProfilSheetState extends State<_EditProfilSheet> {
  final _nama = TextEditingController(text: namaPengguna.value);
  final _lokasi = TextEditingController(text: lokasiPengguna.value);
  String? _errNama, _errLokasi;

  @override
  void dispose() {
    _nama.dispose();
    _lokasi.dispose();
    super.dispose();
  }

  void _simpan() {
    final n = _nama.text.trim();
    final l = _lokasi.text.trim();
    setState(() {
      _errNama = n.length < 3 ? 'Nama minimal 3 karakter' : null;
      _errLokasi = l.isEmpty ? 'Lokasi wajib diisi' : null;
    });
    if (_errNama != null || _errLokasi != null) return;
    namaPengguna.value = n;
    lokasiPengguna.value = l;
    final m = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    m.showSnackBar(const SnackBar(content: Text('Profil diperbarui')));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Edit Profil', style: _judul),
        const SizedBox(height: 16),
        Row(children: [
          AvatarFoto(radius: 28),
          const SizedBox(width: 14),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () => gantiFotoProfil(context),
            icon: const Icon(Icons.photo_camera_outlined),
            label: const Text('Ganti Foto'),
          ),
        ]),
        const SizedBox(height: 16),        
        TextField(controller: _nama, decoration: InputDecoration(labelText: 'Nama lengkap', prefixIcon: const Icon(Icons.person_outline), errorText: _errNama)),
        const SizedBox(height: 12),
        TextField(controller: _lokasi, decoration: InputDecoration(labelText: 'Lokasi', prefixIcon: const Icon(Icons.place_outlined), errorText: _errLokasi)),
        const SizedBox(height: 16),
        FilledButton(onPressed: _simpan, child: const Text('Simpan Perubahan')),
      ]),
    );
  }
}

class _DetailPesananSheet extends StatelessWidget {
  final Pesanan p;
  const _DetailPesananSheet(this.p);

  Widget _langkah(IconData ic, String t, bool selesai, bool aktif) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: selesai ? kGreen : (aktif ? kMint : kField),
            child: Icon(selesai ? Icons.check : ic, size: 16, color: selesai ? Colors.white : (aktif ? kGreen : kMuted)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(t, style: TextStyle(fontWeight: selesai || aktif ? FontWeight.bold : FontWeight.normal, color: selesai || aktif ? kInk : kMuted)),
          ),
        ]),
      );

  Widget _baris(IconData i, String label, String isi) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(i, size: 20, color: kGreen),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: const TextStyle(color: kMuted, fontSize: 12)),
              Text(isi, style: _bold),
            ]),
          ),
        ]),
      );

  void _maju(BuildContext ctx) {
    final m = ScaffoldMessenger.of(ctx);
    majuStatusPesanan(p);
    m.showSnackBar(SnackBar(
      content: Text(p.status == 2
          ? 'Penjemputan selesai! ${rp(p.total)} masuk ke Dompet Hijau, +${kgRingkas(p.kg)} kg terdaur'
          : 'Mitra berangkat menuju lokasimu'),
    ));
  }

  Future<void> _batal(BuildContext ctx) async {
    final ya = await showDialog<bool>(
      context: ctx,
      builder: (d) => AlertDialog(
        title: const Text('Batalkan pesanan?'),
        content: Text('Pesanan ${p.kode} akan dibatalkan.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Tidak')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(120, 44)),
            onPressed: () => Navigator.pop(d, true),
            child: const Text('Ya, Batalkan'),
          ),
        ],
      ),
    );
    if (ya == true) {
      batalkanPesanan(p);
      if (ctx.mounted) ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('Pesanan ${p.kode} dibatalkan')));
    }
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<List<Pesanan>>(
        valueListenable: pesananList,
        builder: (ctx, _, __) {
          final s = p.status;
          final stage = s.clamp(0, 2);
          bool done(int i) => stage == 2 || i < stage;
          bool aktif(int i) => stage < 2 && i == stage;
          final jam = '${p.dibuat.hour.toString().padLeft(2, '0')}:${p.dibuat.minute.toString().padLeft(2, '0')}';
          return ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * .85),
            child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), children: [
              Row(children: [Expanded(child: Text(p.kode, style: _judul)), statusPill(s)]),
              Text('Dibuat hari ini pukul $jam', style: const TextStyle(color: kMuted, fontSize: 12)),
              const SizedBox(height: 12),
              if (s == 3)
                const Panel(
                  color: Color(0xFFFFE0E0),
                  child: Row(children: [
                    Icon(Icons.cancel_outlined, color: Colors.red),
                    SizedBox(width: 12),
                    Expanded(child: Text('Pesanan ini dibatalkan.')),
                  ]),
                )
              else ...[
                _langkah(Icons.receipt_long_outlined, 'Pesanan diterima', done(0), aktif(0)),
                _langkah(Icons.local_shipping_outlined, 'Mitra dalam perjalanan', done(1), aktif(1)),
                _langkah(Icons.verified_outlined, 'Sampah dijemput, hasil masuk Dompet Hijau', done(2), aktif(2)),
              ],
              const Divider(height: 28),
              const Text('Sampah yang dijemput', style: _bold),
              const SizedBox(height: 6),
              for (final e in p.items)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(children: [
                    Expanded(child: Text('${e.nama}  •  ${e.qty} ${e.unit}')),
                    Text(rp(e.subtotal), style: _bold),
                  ]),
                ),
              const Divider(height: 24),
              Row(children: [
                const Expanded(child: Text('Total estimasi', style: _bold)),
                Text(rp(p.total), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: kGreen)),
              ]),
              const SizedBox(height: 4),
              Align(alignment: Alignment.centerLeft, child: Pill('+${p.poin} Poin Bumi', bg: kGreen, fg: Colors.white, icon: Icons.local_offer_outlined)),
              const Divider(height: 28),
              _baris(Icons.calendar_month, 'Jadwal penjemputan', '${p.tanggal}\n${p.slot}'),
              _baris(Icons.place_outlined, p.label, p.alamat),
              if (p.catatan.isNotEmpty) _baris(Icons.edit_note, 'Catatan untuk driver', p.catatan),
              const SizedBox(height: 12),
              if (s < 2) ...[
                FilledButton.icon(
                  onPressed: () => _maju(ctx),
                  icon: const Icon(Icons.fast_forward),
                  label: Text(s == 0 ? 'Simulasi: mitra berangkat' : 'Simulasi: penjemputan selesai'),
                ),
                const SizedBox(height: 4),
                const Text('Tombol simulasi hanya untuk demo, karena belum ada mitra sungguhan.', textAlign: TextAlign.center, style: TextStyle(color: kMuted, fontSize: 11)),
              ],
              if (s == 0) ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => _batal(ctx),
                  icon: const Icon(Icons.close, color: Colors.red),
                  label: const Text('Batalkan Pesanan', style: TextStyle(color: Colors.red)),
                ),
              ],
            ]),
          );
        },
      );
}