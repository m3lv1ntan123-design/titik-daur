import 'package:flutter/material.dart';
import '../aksi.dart';
import '../responsive.dart';
import '../theme.dart';
import '../widgets.dart';

/// Pesan Penjemputan bertahap (wizard) + daftar "Pesanan Saya".
class _Item {
  final String nama, ket, unit;
  final int harga;
  final IconData icon;
  int qty;
  _Item(this.nama, this.ket, this.harga, this.qty, this.unit, this.icon);
}

/// Semua jenis sampah yang bisa dipilih: nama, keterangan, harga, satuan, ikon, jumlah awal.
const _katalog = [
  ('Botol Plastik PET & Gelas', 'Rp 3.500 / kg • Bersih & kering', 3500, 'kg', Icons.local_drink_outlined, 8),
  ('Kardus & Kertas Bekas', 'Rp 2.500 / kg • Terlipat rapi', 2500, 'kg', Icons.inventory_2_outlined, 15),
  ('Minyak Jelantah', 'Rp 7.000 / liter • Jeriken tertutup', 7000, 'liter', Icons.oil_barrel_outlined, 5),
  ('Kaca & Botol Kaca', 'Rp 1.500 / kg • Utuh, tanpa tutup', 1500, 'kg', Icons.wine_bar_outlined, 1),
  ('Logam & Kaleng', 'Rp 6.000 / kg • Dibilas bersih', 6000, 'kg', Icons.hardware, 1),
  ('E-Waste Kecil', 'Rp 4.000 / kg • Kabel, charger, HP lama', 4000, 'kg', Icons.devices_other, 1),
];

/// Isi awal pesanan: tiga jenis pertama di katalog.
List<_Item> _defaultItems() => [for (final k in _katalog.take(3)) _Item(k.$1, k.$2, k.$3, k.$6, k.$4, k.$5)];
class PesananScreen extends StatefulWidget {
  const PesananScreen({super.key});
  @override
  State<PesananScreen> createState() => _PesananScreenState();
}

class _PesananScreenState extends State<PesananScreen> {
  static const _stepNama = ['Pilih Sampah', 'Alamat & Waktu', 'Konfirmasi'];

  // nama, jam, sisa slot, ikon, jam selesai (untuk cek slot yang sudah lewat)
  static const _slots = [
    ('Pagi Hari', '09:00 - 11:00 WIB', 'Sisa 2 Slot', Icons.wb_twilight, 11),
    ('Siang Hari', '13:00 - 15:00 WIB', 'Sisa 3 Slot', Icons.wb_sunny_outlined, 15),
    ('Sore Hari', '16:00 - 18:00 WIB', 'Sisa 5 Slot', Icons.wb_twilight, 18),
  ];
  static const _bulan = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
  static const _hariNama = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];

  List<_Item> _items = _defaultItems();
  int _tab = 0; // 0 = Pesan Baru, 1 = Pesanan Saya
  int _step = 0;
  bool _selesai = false;
  String _kode = '';
  late DateTime _tanggal;
  int _slot = 1;
  String _label = 'Rumah Utama';
  String _alamat = 'Jl. Tebet Timur Dalam VII No. 14, RT 04 / RW 08, Tebet, Jakarta Selatan';
  String _catatan = 'Taruh di depan pagar samping pot bunga';
  bool _infoTutupTampil = false; // pop up "hari ini tutup" cukup sekali selama masih di luar jam layanan

  @override
  void initState() {
    super.initState();
    _tanggal = _hariIni;
    _pastikanSlot();
  }

  DateTime get _hariIni => DateUtils.dateOnly(DateTime.now());
  int get _total => _items.fold(0, (s, e) => s + e.harga * e.qty);
  String _rp(int v) => 'Rp ${v.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';
  String _tgl(DateTime d) => '${_hariNama[d.weekday - 1]}, ${d.day} ${_bulan[d.month - 1]} ${d.year}';
  String _singkat(DateTime d) => '${d.day} ${_bulan[d.month - 1]}';

  void _info(String t) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

  /// Pop up pemberitahuan supaya user tahu kenapa jadwal berubah / tidak bisa dipilih.
  Future<void> _popup(String judul, String isi) => showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: const Icon(Icons.schedule, color: kGreen, size: 36),
          title: Text(judul),
          content: Text(isi),
          actions: [
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(110, 44)),
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Mengerti'),
            ),
          ],
        ),
      );

  /// Slot ke-[i] hari ini sudah lewat (jam sekarang melewati jam selesai slot).
  bool _slotLewat(int i) => DateTime.now().hour >= _slots[i].$5;
  // kapasitas awal per slot (urutan sama dengan _slots)
  static const _kapasitas = [2, 3, 5];

  /// Jumlah pesanan yang sudah memakai slot ke-[i] pada tanggal yang dipilih.
  int _terpakai(int i) {
    final tgl = _tgl(_tanggal);
    final slot = '${_slots[i].$1}, ${_slots[i].$2}';
    return pesananList.value.where((p) => p.tanggal == tgl && p.slot == slot).length;
  }

  int _sisa(int i) => _kapasitas[i] - _terpakai(i);
  bool _penuh(int i) => _sisa(i) <= 0;

  /// Semua slot hari ini sudah lewat = hari ini tidak bisa dipilih lagi (di luar jam layanan).
  bool get _hariIniTutup => [for (var i = 0; i < _slots.length; i++) _slotLewat(i)].every((e) => e);

  /// Slot ke-[i] pada tanggal yang sedang dipilih tidak bisa dipilih karena sudah lewat.
  bool _lewat(int i) => DateUtils.isSameDay(_tanggal, _hariIni) && _slotLewat(i);

  String get _jamLayanan => '${_slots.first.$2.split(' - ').first} - ${_slots.last.$2.split(' - ').last}';

  String get _pesanTutup =>
      'Penjemputan hari ini sudah tidak tersedia karena sudah di luar jam layanan ($_jamLayanan). Silakan pilih besok atau tanggal lain.';

  /// Pastikan tanggal dan slot yang dipilih masih valid. Mengembalikan pesan kalau hanya slot yang digeser, null kalau tidak ada perubahan atau tanggal yang pindah ke besok.
  String? _pastikanSlot() {
    if (!_lewat(_slot)) return null;
    final lama = _slots[_slot].$1;
    for (var i = 0; i < _slots.length; i++) {
      if (!_lewat(i)) {
        _slot = i;
        return 'Slot $lama hari ini sudah lewat. Jadwal dipindah ke ${_slots[i].$1} (${_slots[i].$2}).';
      }
    }
    _tanggal = _hariIni.add(const Duration(days: 1));
    _slot = 0;
    return null;
  }

  /// Rapikan jadwal, lalu beri tahu user lewat pop up kalau hari ini tidak bisa dipilih atau slot-nya bergeser.
  void _cekJadwal() {
    final geser = _pastikanSlot();
    if (_hariIniTutup) {
      if (_infoTutupTampil) return;
      _infoTutupTampil = true;
      _popup('Hari ini tidak bisa dipilih', _pesanTutup);
    } else {
      _infoTutupTampil = false;
      if (geser != null) _popup('Slot waktu disesuaikan', geser);
    }
  }

  void _reset() {
    _items = _defaultItems();
    _step = 0;
    _selesai = false;
    _tanggal = _hariIni;
    _slot = 1;
    _pastikanSlot();
  }

  void _pesanBaru() => setState(_reset);
  void _lihatPesanan() => setState(() {
        _reset();
        _tab = 1;
      });

  void _lanjut() {
    if (_step == 0) {
      if (_items.isEmpty) return _info('Pilih minimal satu jenis sampah');
      if (_items.any((e) => e.qty < 1)) return _info('Isi jumlah semua sampah dengan benar');
      _cekJadwal();
      setState(() => _step = 1);
    } else if (_step == 1) {
      if (_alamat.trim().isEmpty) return _info('Alamat penjemputan wajib diisi');
      if (_penuh(_slot)) return _info('Slot ini sudah penuh, pilih slot lain');
      if (_lewat(_slot)) {
        // Waktu terus berjalan selama user mengisi form: slot yang tadi dipilih bisa saja sudah lewat.
        _cekJadwal();
        setState(() {});
        return;
      }
      setState(() => _step = 2);
    } else {
      // Konfirmasi: simpan pesanan supaya bisa dilihat di "Pesanan Saya"
      final p = Pesanan(
        kode: 'TD-${DateTime.now().millisecondsSinceEpoch % 90000 + 10000}',
        label: _label,
        alamat: _alamat,
        catatan: _catatan,
        tanggal: _tgl(_tanggal),
        slot: '${_slots[_slot].$1}, ${_slots[_slot].$2}',
        items: [for (final e in _items) PesananItem(e.nama, e.qty, e.unit, e.harga * e.qty)],
        total: _total,
      );
      tambahPesanan(p);
      setState(() {
        _kode = p.kode;
        _selesai = true;
      });
    }
  }

  Future<void> _pilihTanggal() async {
    _pastikanSlot(); // tanggal awal di kalender tidak boleh hari yang sudah tidak bisa dipilih
    final p = await showDatePicker(
      context: context,
      initialDate: _tanggal,
      firstDate: _hariIni,
      lastDate: _hariIni.add(const Duration(days: 30)),
      selectableDayPredicate: (d) => !(DateUtils.isSameDay(d, _hariIni) && _hariIniTutup), // hari ini abu-abu kalau sudah tutup
      helpText: 'Pilih tanggal penjemputan',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (p == null) return;
    setState(() {
      _tanggal = DateUtils.dateOnly(p);
      _pastikanSlot();
    });
  }

  void _ubahAlamat() {
    var label = _label;
    final alamat = TextEditingController(text: _alamat);
    final catatan = TextEditingController(text: _catatan);
    String? error;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (_) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.of(ctx).viewInsets.bottom),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Ubah Lokasi Penjemputan', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Wrap(spacing: 8, children: [
              for (final l in ['Rumah Utama', 'Kantor', 'Kos'])
                ChoiceChip(label: Text(l), selected: label == l, selectedColor: kMint, onSelected: (_) => setS(() => label = l)),
            ]),
            const SizedBox(height: 12),
            TextField(controller: alamat, maxLines: 2, decoration: InputDecoration(labelText: 'Alamat lengkap', errorText: error)),
            const SizedBox(height: 12),
            TextField(controller: catatan, decoration: const InputDecoration(labelText: 'Catatan untuk driver')),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () {
                if (alamat.text.trim().length < 10) {
                  setS(() => error = 'Alamat minimal 10 karakter');
                  return;
                }
                setState(() {
                  _label = label;
                  _alamat = alamat.text.trim();
                  _catatan = catatan.text.trim();
                });
                Navigator.pop(ctx);
              },
              child: const Text('Simpan'),
            ),
          ]),
        ),
      ),
    ).whenComplete(() {
      alamat.dispose();
      catatan.dispose();
    });
  }

  void _tambahKategori() {
    // Semua jenis di katalog yang belum ada di daftar pesanan, termasuk jenis awal yang sudah dihapus.
    final tersedia = _katalog.where((k) => !_items.any((e) => e.nama == k.$1)).toList();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (ctx) => ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * .7),
        child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), children: [
          const Text('Tambah Jenis Sampah', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          if (tersedia.isEmpty) const Padding(padding: EdgeInsets.all(16), child: Text('Semua jenis sampah sudah ditambahkan')),
          for (final k in tersedia)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: IconBox(k.$5, size: 44),
              title: Text(k.$1, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(k.$2),
              trailing: const Icon(Icons.add_circle_outline, color: kGreen),
              onTap: () {
                setState(() => _items.add(_Item(k.$1, k.$2, k.$3, 1, k.$4, k.$5))); // jenis yang ditambah mulai dari 1
                Navigator.pop(ctx);
              },
            ),
        ]),
      ),
    );
  }
  // ---------- Tab Pesan Baru / Pesanan Saya ----------
  Widget _tabBar() => ValueListenableBuilder<List<Pesanan>>(
        valueListenable: pesananList,
        builder: (_, list, __) {
          Widget t(int i, String s) => Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _tab = i),
                  child: Container(
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(color: _tab == i ? kGreen : Colors.transparent, borderRadius: BorderRadius.circular(12)),
                    child: Text(s, style: TextStyle(fontWeight: FontWeight.w600, color: _tab == i ? Colors.white : kInk)),
                  ),
                ),
              );
          return Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(16)),
            child: Row(children: [t(0, 'Pesan Baru'), t(1, list.isEmpty ? 'Pesanan Saya' : 'Pesanan Saya (${list.length})')]),
          );
        },
      );

  /// Banner di Pesan Baru kalau masih ada pesanan aktif.
  Widget _bannerAktif() => ValueListenableBuilder<List<Pesanan>>(
        valueListenable: pesananList,
        builder: (_, list, __) {
          final n = list.where((p) => p.status < 2).length;
          if (n == 0) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => setState(() => _tab = 1),
              child: Panel(
                color: kMint,
                child: Row(children: [
                  const Icon(Icons.local_shipping_outlined, color: kGreen),
                  const SizedBox(width: 12),
                  Expanded(child: Text('Kamu punya $n pesanan aktif', style: const TextStyle(fontWeight: FontWeight.bold))),
                  const Text('Lihat', style: TextStyle(color: kGreen, fontWeight: FontWeight.bold)),
                  const Icon(Icons.chevron_right, color: kGreen),
                ]),
              ),
            ),
          );
        },
      );

  Widget _kartuPesanan(Pesanan p) {
    final lain = p.items.length - 1;
    final pertama = p.items.first;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => detailPesanan(context, p),
        child: Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(p.kode, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
              statusPill(p.status),
            ]),
            const SizedBox(height: 10),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.calendar_month, size: 18, color: kGreen),
              const SizedBox(width: 8),
              Expanded(child: Text('${p.tanggal}\n${p.slot}', style: const TextStyle(fontSize: 13))),
            ]),
            const SizedBox(height: 6),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.place_outlined, size: 18, color: kGreen),
              const SizedBox(width: 8),
              Expanded(child: Text('${p.label} • ${p.alamat}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: kMuted))),
            ]),
            const SizedBox(height: 6),
            Text('${pertama.nama} ${pertama.qty} ${pertama.unit}${lain > 0 ? '  +$lain lainnya' : ''}', style: const TextStyle(fontSize: 13)),
            const Divider(height: 20),
            Row(children: [
              const Expanded(child: Text('Estimasi diterima', style: TextStyle(color: kMuted))),
              Text(_rp(p.total), style: const TextStyle(fontWeight: FontWeight.w800, color: kGreen)),
              const SizedBox(width: 6),
              const Icon(Icons.chevron_right, color: kMuted),
            ]),
          ]),
        ),
      ),
    );
  }

  Widget _tabPesananSaya(bool wide) => ValueListenableBuilder<List<Pesanan>>(
        valueListenable: pesananList,
        builder: (_, list, __) {
          if (list.isEmpty) {
            return Panel(
              child: Column(children: [
                const CircleAvatar(radius: 32, backgroundColor: kMint, child: Icon(Icons.receipt_long_outlined, size: 32, color: kGreen)),
                gap,
                const Text('Belum ada pesanan', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                const Text('Pesanan penjemputan yang kamu buat akan muncul di sini.', textAlign: TextAlign.center, style: TextStyle(color: kMuted)),
                gap,
                FilledButton(onPressed: () => setState(() => _tab = 0), child: const Text('Buat Pesanan')),
              ]),
            );
          }
          final kartu = [for (final p in list) _kartuPesanan(p)];
          if (!wide) return Column(children: kartu);
          return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Column(children: [for (var i = 0; i < kartu.length; i += 2) kartu[i]])),
            const SizedBox(width: 16),
            Expanded(child: Column(children: [for (var i = 1; i < kartu.length; i += 2) kartu[i]])),
          ]);
        },
      );

  // ---------- Stepper ----------
  Widget _stepItem(int i) {
    final selesai = i < _step;
    final aktif = i <= _step;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: selesai ? () => setState(() => _step = i) : null,
        child: Row(children: [
          CircleAvatar(
            radius: 12,
            backgroundColor: aktif ? kGreen : kField,
            child: selesai
                ? const Icon(Icons.check, size: 14, color: Colors.white)
                : Text('${i + 1}', style: TextStyle(color: aktif ? Colors.white : kInk, fontSize: 12)),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              _stepNama[i],
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontWeight: i == _step ? FontWeight.bold : FontWeight.normal, color: aktif ? kInk : kMuted, fontSize: 12),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _stepper() => Panel(
        child: Column(children: [
          Row(children: [for (var i = 0; i < 3; i++) _stepItem(i)]),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(value: (_step + 1) / 3, minHeight: 6, color: kGreen, backgroundColor: kField),
          ),
        ]),
      );

  // ---------- Komponen bersama ----------
  Widget _barang(_Item e) => Container(
        key: ObjectKey(e), // supaya isi kolom jumlah ikut barangnya saat ada barang yang dihapus
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(16)),
        child: Column(children: [
          Row(children: [
            IconBox(e.icon, size: 52, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(e.nama, style: const TextStyle(fontWeight: FontWeight.bold)),
                Text(e.ket, style: const TextStyle(color: kMuted, fontSize: 12)),
              ]),
            ),
            IconButton(onPressed: () => setState(() => _items.remove(e)), icon: const Icon(Icons.close, size: 18)),
          ]),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 8,
            children: [
              Row(mainAxisSize: MainAxisSize.min, children: [
                const Text('Subtotal: ', style: TextStyle(color: kMuted, fontSize: 12)),
                Text(_rp(e.harga * e.qty), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ]),
              QtyInput(
                fill: Colors.white,
                value: e.qty > 0 ? e.qty.toDouble() : null, // qty 0 = isian belum valid
                unit: e.unit,
                onChanged: (v) => setState(() => e.qty = v?.round() ?? 0),
              ),
            ],
          ),
        ]),
      );

  Widget _hasilCard() => Panel(
        color: kMint,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Text('HASIL PENJUALAN', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
            const Spacer(),
            Pill('+${_total ~/ 838} Poin Bumi', bg: kGreen, fg: Colors.white, icon: Icons.local_offer_outlined),
          ]),
          const SizedBox(height: 6),
          const Text('Total Estimasi Diterima'),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(_rp(_total), style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: kGreen)),
            const Text(' / masuk Dompet Hijau', style: TextStyle(fontSize: 12)),
          ]),
          const SizedBox(height: 6),
          const Text('Berat final akan ditimbang ulang di tempat oleh timbangan digital mitra.', style: TextStyle(fontSize: 12)),
        ]),
      );

  Widget _lokasiPanel({bool ringkas = false}) => Panel(
        child: Column(children: [
          Row(children: [
            const IconBox(Icons.place, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_label, style: const TextStyle(fontWeight: FontWeight.bold)),
                Text(_alamat, style: const TextStyle(color: kMuted, fontSize: 13)),
              ]),
            ),
            TextButton(onPressed: ringkas ? () => setState(() => _step = 1) : _ubahAlamat, child: const Text('Ubah', style: TextStyle(color: kGreen, fontWeight: FontWeight.bold))),
          ]),
          const SizedBox(height: 10),
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: ringkas ? null : _ubahAlamat,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(12)),
              child: Row(children: [
                const Icon(Icons.edit_note, size: 20),
                const SizedBox(width: 8),
                Expanded(child: Text(_catatan.isEmpty ? 'Tambah catatan untuk driver' : 'Catatan: $_catatan', style: const TextStyle(fontSize: 13))),
              ]),
            ),
          ),
        ]),
      );

  Widget _hariChip(int offset, String a) {
    final d = _hariIni.add(Duration(days: offset));
    final on = DateUtils.isSameDay(_tanggal, d);
    final mati = offset == 0 && _hariIniTutup; // "Hari Ini" sudah tidak bisa dipilih
    return Expanded(
      child: Opacity(
        opacity: mati ? .5 : 1,
        child: GestureDetector(
          onTap: () {
            if (mati) {
              _popup('Hari ini tidak bisa dipilih', _pesanTutup);
              return;
            }
            setState(() {
              _tanggal = d;
              _pastikanSlot();
            });
          },
          child: Container(
            margin: EdgeInsets.only(right: offset < 2 ? 8 : 0),
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(color: on ? kGreen : kField, borderRadius: BorderRadius.circular(14)),
            child: Column(children: [
              Text(a, style: TextStyle(fontSize: 12, color: on ? Colors.white70 : kMuted)),
              Text(_singkat(d), style: TextStyle(fontWeight: FontWeight.bold, color: on ? Colors.white : kInk)),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _slotTile(int i) {
    final s = _slots[i];
    final penuh = _penuh(i);
    final mati = _lewat(i) || penuh;
    final on = _slot == i && !mati;
    return Opacity(
      opacity: mati ? .5 : 1,
      child: GestureDetector(
        onTap: mati ? null : () => setState(() => _slot = i),
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: on ? kGreen : kField, borderRadius: BorderRadius.circular(14)),
          child: Row(children: [
            Icon(s.$4, color: on ? Colors.white : kMuted),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.$1, style: TextStyle(fontWeight: FontWeight.bold, color: on ? Colors.white : kInk)),
                Text(s.$2, style: TextStyle(fontSize: 12, color: on ? Colors.white70 : kMuted)),
              ]),
            ),
            if (_lewat(i))
              const Pill('Sudah lewat', bg: Colors.black12, fg: kMuted)
            else if (penuh)
              const Pill('Penuh', bg: Colors.black12, fg: kMuted)
            else if (on)
              const Pill('Dipilih', bg: Colors.white24, fg: Colors.white, icon: Icons.check)
            else
              Pill('Sisa ${_sisa(i)} Slot', bg: kMint),
          ]),
        ),
      ),
    );
  }
  // ---------- Isi tiap tahap ----------
  Widget _tahap1(bool wide) {
    final kiri = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SectionHead('Jenis Sampah & Estimasi'),
      const Text('Tentukan taksiran berat sampah untuk penjemputan mitra', style: TextStyle(color: kMuted)),
      gap,
      if (_items.isEmpty) const Panel(child: Center(child: Padding(padding: EdgeInsets.all(12), child: Text('Belum ada sampah dipilih')))),
      for (final e in _items) _barang(e),
      OutlinedButton.icon(onPressed: _tambahKategori, icon: const Icon(Icons.add_circle_outline), label: const Text('Tambah Kategori Lain (Kaca, Logam, E-Waste)')),
    ]);
    final kanan = Column(children: [
      _hasilCard(),
      gap,
      const Panel(
        color: kField,
        child: Row(children: [
          Icon(Icons.lightbulb_outline, color: kGreen),
          SizedBox(width: 12),
          Expanded(child: Text('Tips: pilah dan bersihkan sampah sebelum dijemput supaya harga setornya lebih tinggi.', style: TextStyle(fontSize: 13))),
        ]),
      ),
    ]);
    return Cols(wide: wide, left: kiri, right: kanan, lf: 1, rf: 1);
  }

  Widget _tahap2(bool wide) {
    final kiri = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionHead('Lokasi Penjemputan', action: 'Lihat Peta', onAction: () => navIndex.value = 1),
      _lokasiPanel(),
    ]);
    final kanan = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SectionHead('Jadwal Penjemputan', action: 'Pilih slot luang Anda'),
      Row(children: [_hariChip(0, 'Hari Ini'), _hariChip(1, 'Besok'), _hariChip(2, 'Lusa')]),
      const SizedBox(height: 10),
      InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: _pilihTanggal,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: kGreen.withAlpha(90))),
          child: Row(children: [
            const Icon(Icons.calendar_month, color: kGreen),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Tanggal penjemputan', style: TextStyle(color: kMuted, fontSize: 12)),
                Text(_tgl(_tanggal), style: const TextStyle(fontWeight: FontWeight.bold)),
              ]),
            ),
            const Text('Pilih tanggal lain', style: TextStyle(color: kGreen, fontWeight: FontWeight.bold, fontSize: 12)),
            const Icon(Icons.chevron_right, color: kGreen),
          ]),
        ),
      ),
      const SizedBox(height: 10),
      for (var i = 0; i < _slots.length; i++) _slotTile(i),
      const Panel(
        color: kField,
        child: Row(children: [
          Icon(Icons.verified_user_outlined, color: kGreen),
          SizedBox(width: 12),
          Expanded(child: Text('Mitra Berlisensi Titik Daur: driver terverifikasi membawa timbangan presisi berstandar SNI.', style: TextStyle(fontSize: 13))),
        ]),
      ),
    ]);
    return Cols(wide: wide, left: kiri, right: kanan, lf: 1, rf: 1);
  }

  Widget _tahap3(bool wide) {
    final kiri = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionHead('Ringkasan Sampah', action: 'Ubah', onAction: () => setState(() => _step = 0)),
      Panel(
        child: Column(children: [
          for (final e in _items)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(children: [
                IconBox(e.icon, size: 40),
                const SizedBox(width: 12),
                Expanded(child: Text(e.nama, style: const TextStyle(fontWeight: FontWeight.w600))),
                Text('${e.qty} ${e.unit}', style: const TextStyle(color: kMuted)),
                const SizedBox(width: 12),
                Text(_rp(e.harga * e.qty), style: const TextStyle(fontWeight: FontWeight.bold)),
              ]),
            ),
          const Divider(),
          Row(children: [
            const Expanded(child: Text('Total estimasi', style: TextStyle(fontWeight: FontWeight.bold))),
            Text(_rp(_total), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: kGreen)),
          ]),
        ]),
      ),
      gap,
      _hasilCard(),
    ]);
    final kanan = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SectionHead('Lokasi Penjemputan'),
      _lokasiPanel(ringkas: true),
      gap,
      SectionHead('Jadwal Penjemputan', action: 'Ubah', onAction: () => setState(() => _step = 1)),
      Panel(
        child: Column(children: [
          Row(children: [
            const Icon(Icons.calendar_month, color: kGreen),
            const SizedBox(width: 12),
            Expanded(child: Text(_tgl(_tanggal), style: const TextStyle(fontWeight: FontWeight.bold))),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Icon(_slots[_slot].$4, color: kGreen),
            const SizedBox(width: 12),
            Expanded(child: Text('${_slots[_slot].$1}, ${_slots[_slot].$2}')),
          ]),
        ]),
      ),
      gap,
      const Panel(
        color: kField,
        child: Row(children: [
          Icon(Icons.account_balance_wallet_outlined, color: kGreen),
          SizedBox(width: 12),
          Expanded(child: Text('Hasil penjualan masuk ke Dompet Hijau setelah sampah ditimbang oleh mitra.', style: TextStyle(fontSize: 13))),
        ]),
      ),
    ]);
    return Cols(wide: wide, left: kiri, right: kanan, lf: 1, rf: 1);
  }

  Widget _sukses() => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Panel(
            padding: const EdgeInsets.all(28),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const CircleAvatar(radius: 36, backgroundColor: kMint, child: Icon(Icons.check_circle, size: 48, color: kGreen)),
              const SizedBox(height: 16),
              const Text('Pesanan Terkirim!', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Pill('Kode pesanan $_kode', bg: kField, fg: kInk, icon: Icons.confirmation_number_outlined),
              const SizedBox(height: 16),
              Text(
                'Mitra Titik Daur akan menjemput pada ${_tgl(_tanggal)}, ${_slots[_slot].$2}, di $_label.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: kMuted),
              ),
              const SizedBox(height: 8),
              Text('Estimasi diterima ${_rp(_total)}', style: const TextStyle(fontWeight: FontWeight.bold, color: kGreen)),
              const SizedBox(height: 24),
              FilledButton.icon(onPressed: _lihatPesanan, icon: const Icon(Icons.receipt_long_outlined), label: const Text('Lihat Pesanan Saya')),
              const SizedBox(height: 10),
              OutlinedButton(onPressed: _pesanBaru, child: const Text('Buat Pesanan Baru')),
              const SizedBox(height: 4),
              TextButton(onPressed: () => navIndex.value = 0, child: const Text('Kembali ke Beranda')),
            ]),
          ),
        ),
      );

  Widget _barBawah() {
    final kg = _items.where((e) => e.unit == 'kg').fold(0, (s, e) => s + e.qty);
    final lt = _items.where((e) => e.unit == 'liter').fold(0, (s, e) => s + e.qty);
    final label = ['Lanjut: Alamat & Waktu', 'Lanjut: Konfirmasi', 'Konfirmasi Pesanan'][_step];
    return Container(
      color: Colors.white,
      padding: EdgeInsets.fromLTRB(16, 10, 16, MediaQuery.of(context).size.width < kWide ? 36 : 10),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Row(children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_step == 0 ? 'Total Muatan' : 'Estimasi', style: const TextStyle(color: kMuted, fontSize: 12)),
              Text(
                _step == 0 ? '$kg kg${lt > 0 ? '  +$lt L' : ''}' : _rp(_total),
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
            ]),
            const SizedBox(width: 16),
            if (_step > 0) ...[
              OutlinedButton(
                style: OutlinedButton.styleFrom(minimumSize: const Size(110, 52)),
                onPressed: () => setState(() => _step--),
                child: const Text('Kembali'),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: FilledButton(
                onPressed: (_step == 0 && _items.isEmpty) ? null : _lanjut,
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(label),
                  const SizedBox(width: 8),
                  Icon(_step == 2 ? Icons.check : Icons.arrow_forward, size: 20),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Expanded(
        child: AdaptivePage(
          key: ValueKey('$_tab$_step$_selesai'), // ganti tab / tahap = scroll kembali ke atas
          builder: (wide) => Column(children: [
            const Row(children: [
              Icon(Icons.local_shipping_outlined, color: kGreen),
              SizedBox(width: 8),
              Expanded(child: Text('Pesan Penjemputan', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800))),
              Pill('Pickup Kilat'),
            ]),
            gap,
            _tabBar(),
            gap,
            if (_tab == 1)
              _tabPesananSaya(wide)
            else if (_selesai)
              _sukses()
            else ...[
              _bannerAktif(),
              _stepper(),
              gap,
              if (_step == 0) _tahap1(wide) else if (_step == 1) _tahap2(wide) else _tahap3(wide), 
            ],
          ]),
        ),
      ),
      if (_tab == 0 && !_selesai) _barBawah(),
    ]);
  }
}