import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../aksi.dart';
import '../responsive.dart';
import '../theme.dart';
import '../widgets.dart';

/// Laporan lokasi baru yang dikirim pengguna (disimpan sementara di memori).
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

/// Komponen Material 3: TextFormField, kotak kategori, time picker, dropdown, dialog, image picker.
class LaporScreen extends StatefulWidget {
  const LaporScreen({super.key});
  @override
  State<LaporScreen> createState() => _LaporScreenState();
}

class _LaporScreenState extends State<LaporScreen> {
  static const _opsi = ['Plastik', 'Kertas & Kardus', 'E-Waste', 'Kaca & Botol', 'Logam / Kaleng', 'Minyak Jelantah'];
  static const _hariOpsi = ['Senin - Sabtu (Aktif)', 'Senin - Jumat', 'Setiap Hari'];
  static const _posAnda = Alignment(.05, .12); // posisi "Lokasi Anda" di peta ilustrasi

  final _key = GlobalKey<FormState>();
  final _nama = TextEditingController();
  final _catatan = TextEditingController();
  final _jenis = <String>{};
  Uint8List? _foto;
  String _namaFoto = '';
  String? _errFoto, _errKategori, _errJam;
  TimeOfDay _buka = const TimeOfDay(hour: 8, minute: 0), _tutup = const TimeOfDay(hour: 15, minute: 0);
  String _hari = _hariOpsi.first;
  Alignment _pos = _posAnda;

  @override
  void dispose() {
    _nama.dispose();
    _catatan.dispose();
    super.dispose();
  }

  // ---------- Util ----------
  int _menit(TimeOfDay t) => t.hour * 60 + t.minute;
  String _jam(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')} WIB';
  String _ukuran(int b) => b >= 1048576 ? '${(b / 1048576).toStringAsFixed(1)} MB' : '${(b / 1024).round()} KB';

  /// Koordinat dihitung dari posisi pin di peta ilustrasi (simulasi, bukan GPS sungguhan).
  String _koordinat(Alignment a) {
    final lat = 6.2088 + a.y * 0.006;
    final lng = 106.8456 + a.x * 0.008;
    return '${lat.toStringAsFixed(4)}° S, ${lng.toStringAsFixed(4)}° E';
  }

  // ---------- Aksi ----------
  Future<void> _pilihFoto() async {
    final f = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (f == null) return;
    final n = f.name.toLowerCase();
    if (!(n.endsWith('.jpg') || n.endsWith('.jpeg') || n.endsWith('.png'))) {
      setState(() => _errFoto = 'Format foto harus JPG atau PNG');
      return;
    }
    final bytes = await f.readAsBytes();
    if (bytes.length > 5 * 1024 * 1024) {
      setState(() => _errFoto = 'Ukuran foto maksimal 5 MB (foto ini ${_ukuran(bytes.length)})');
      return;
    }
    if (!mounted) return;
    setState(() {
      _foto = bytes;
      _namaFoto = f.name;
      _errFoto = null;
    });
  }

  Future<void> _pilihJam(bool buka) async {
    final t = await showTimePicker(
      context: context,
      initialTime: buka ? _buka : _tutup,
      helpText: buka ? 'Jam buka' : 'Jam tutup',
      builder: (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(alwaysUse24HourFormat: true), child: w!),
    );
    if (t == null) return;
    setState(() {
      if (buka) {
        _buka = t;
      } else {
        _tutup = t;
      }
      _errJam = null;
    });
  }

  void _ubahDiPeta() {
    var pos = _pos;
    showDialog<void>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setS) => Dialog(
          insetPadding: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Pilih Titik Lokasi', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const Text('Ketuk peta untuk menaruh pin tepat di lokasi bank sampah.', style: TextStyle(color: kMuted)),
                const SizedBox(height: 12),
                SizedBox(
                  height: 300,
                  child: LayoutBuilder(
                    builder: (c, box) => GestureDetector(
                      onTapDown: (d) => setS(() {
                        final x = ((d.localPosition.dx / box.maxWidth) * 2 - 1).clamp(-.85, .85).toDouble();
                        final y = ((d.localPosition.dy / box.maxHeight) * 2 - 1).clamp(-.85, .85).toDouble();
                        pos = Alignment(x, y);
                      }),
                      child: FakeMap(lokasiAnda: false, pins: [MapPin(pos, aktif: true)]),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(children: [
                  const Icon(Icons.place_outlined, size: 18, color: kGreen),
                  const SizedBox(width: 6),
                  Expanded(child: Text(_koordinat(pos), style: const TextStyle(fontWeight: FontWeight.bold))),
                  TextButton.icon(
                    onPressed: () => setS(() => pos = _posAnda),
                    icon: const Icon(Icons.my_location, size: 18),
                    label: const Text('Pakai lokasi saya'),
                  ),
                ]),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal'))),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        setState(() => _pos = pos);
                        Navigator.pop(ctx);
                      },
                      child: const Text('Pakai Titik Ini'),
                    ),
                  ),
                ]),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  void _kirim() {
    final okForm = _key.currentState!.validate();
    setState(() {
      _errFoto = _foto == null ? 'Foto lokasi wajib diunggah' : _errFoto;
      _errKategori = _jenis.isEmpty ? 'Pilih minimal satu kategori sampah' : null;
      _errJam = _menit(_tutup) <= _menit(_buka) ? 'Jam tutup harus setelah jam buka' : null;
    });
    if (!okForm || _errFoto != null || _errKategori != null || _errJam != null) return;

    final l = Laporan(
      kode: 'LP-${DateTime.now().millisecondsSinceEpoch % 90000 + 10000}',
      nama: _nama.text.trim(),
      alamat: _catatan.text.trim(),
      kategori: _jenis.join(', '),
      jam: '${_jam(_buka)} - ${_jam(_tutup)}',
      hari: _hari,
      koordinat: _koordinat(_pos),
      waktu: DateTime.now(),
    );
    laporanSaya.value = [l, ...laporanSaya.value];
    _sukses(l);
  }

  void _reset() {
    setState(() {
      _nama.clear();
      _catatan.clear();
      _jenis.clear();
      _foto = null;
      _namaFoto = '';
      _errFoto = _errKategori = _errJam = null;
      _buka = const TimeOfDay(hour: 8, minute: 0);
      _tutup = const TimeOfDay(hour: 15, minute: 0);
      _hari = _hariOpsi.first;
      _pos = _posAnda;
    });
    _key.currentState?.reset();
  }

  Future<void> _sukses(Laporan l) async {
    final lihat = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const CircleAvatar(radius: 28, backgroundColor: kMint, child: Icon(Icons.check_circle, size: 36, color: kGreen)),
        title: const Text('Laporan Terkirim!'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Pill('Kode laporan ${l.kode}', bg: kField, fg: kInk, icon: Icons.confirmation_number_outlined),
          const SizedBox(height: 12),
          Text(
            '${l.nama} akan diverifikasi tim kurator dalam 1x24 jam. Kamu mendapat +50 Poin Bumi setelah laporan terverifikasi.',
            textAlign: TextAlign.center,
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Selesai')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(160, 44)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Lihat Laporan Saya'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (lihat == true) {
      _reset();
      _laporanSayaSheet();
    } else {
      Navigator.pop(context);
    }
  }

  void _verifikasi(Laporan l) {
    if (l.terverifikasi) return;
    l.terverifikasi = true;
    poinBumi.value += 50;
    laporanSaya.value = [...laporanSaya.value];
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Laporan ${l.kode} terverifikasi! +50 Poin Bumi')));
  }

  Widget _statusLaporan(Laporan l) => l.terverifikasi
      ? const Pill('Terverifikasi', icon: Icons.verified_outlined)
      : const Pill('Menunggu Verifikasi', bg: kPeach, fg: Color(0xFF7A4100), icon: Icons.schedule);

  void _laporanSayaSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (_) => ValueListenableBuilder<List<Laporan>>(
        valueListenable: laporanSaya,
        builder: (ctx, list, __) => ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * .75),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Padding(padding: EdgeInsets.fromLTRB(20, 0, 20, 8), child: Text('Laporan Saya', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
            if (list.isEmpty)
              const Padding(padding: EdgeInsets.all(28), child: Center(child: Text('Belum ada laporan.\nKirim data lokasi baru lewat form Lapor.', textAlign: TextAlign.center))),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                itemCount: list.length,
                separatorBuilder: (_, __) => const Divider(height: 24),
                itemBuilder: (_, i) {
                  final l = list[i];
                  return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Text(l.nama, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
                      _statusLaporan(l),
                    ]),
                    const SizedBox(height: 4),
                    Text('${l.kode} • ${l.kategori}', style: const TextStyle(color: kMuted, fontSize: 12)),
                    Text('${l.hari}, ${l.jam}', style: const TextStyle(fontSize: 13)),
                    Text(l.koordinat, style: const TextStyle(color: kMuted, fontSize: 12)),
                    Text(l.alamat, style: const TextStyle(fontSize: 13)),
                    if (!l.terverifikasi) ...[
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(40)),
                        onPressed: () => _verifikasi(l),
                        icon: const Icon(Icons.fast_forward, size: 18),
                        label: const Text('Simulasi: kurator memverifikasi'),
                      ),
                    ],
                  ]);
                },
              ),
            ),
          ]),
        ),
      ),
    );
  }

  // ---------- Tampilan ----------
  Widget _lbl(String t, {String? sub}) => Padding(
        padding: const EdgeInsets.only(bottom: 8, top: 4),
        child: Row(children: [
          Text(t, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          if (sub != null) Text('  $sub', style: const TextStyle(color: kMuted, fontSize: 12)),
        ]),
      );

  Widget _error(String? t) => t == null
      ? const SizedBox.shrink()
      : Padding(padding: const EdgeInsets.only(top: 6, left: 4), child: Text(t, style: const TextStyle(color: Colors.red, fontSize: 12)));

  Widget _jamBox(bool buka) => Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _pilihJam(buka),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: _errJam != null ? Border.all(color: Colors.red) : null,
            ),
            child: Row(children: [
              const Icon(Icons.schedule, color: kMuted),
              const SizedBox(width: 10),
              Text(_jam(buka ? _buka : _tutup)),
            ]),
          ),
        ),
      );

  Widget _fotoBagian() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _lbl('Foto Lokasi / Bank Sampah *'),
        InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: _pilihFoto,
          child: Container(
            height: 150,
            width: double.infinity,
            decoration: BoxDecoration(
              color: kField,
              borderRadius: BorderRadius.circular(20),
              border: _errFoto != null ? Border.all(color: Colors.red) : null,
            ),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              const CircleAvatar(radius: 28, backgroundColor: kMint, child: Icon(Icons.add_a_photo_outlined, color: kGreen)),
              const SizedBox(height: 8),
              Text(_foto == null ? 'Klik untuk tambah foto' : 'Klik untuk ganti foto', style: const TextStyle(fontWeight: FontWeight.bold)),
              const Text('(JPG, PNG • Maks. 5MB)', style: TextStyle(color: kMuted, fontSize: 12)),
            ]),
          ),
        ),
        _error(_errFoto),
        if (_foto != null) ...[
          const SizedBox(height: 10),
          Panel(
            padding: const EdgeInsets.all(10),
            child: Row(children: [
              ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.memory(_foto!, width: 48, height: 48, fit: BoxFit.cover)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_namaFoto, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text('${_ukuran(_foto!.length)} • Siap diunggah', style: const TextStyle(color: kMuted, fontSize: 12)),
                ]),
              ),
              IconButton(
                tooltip: 'Hapus foto',
                onPressed: () => setState(() {
                  _foto = null;
                  _namaFoto = '';
                }),
                icon: const Icon(Icons.delete_outline, color: Colors.red),
              ),
            ]),
          ),
        ],
      ]);

  Widget _kategoriBagian() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _lbl('Kategori Sampah yang Diterima', sub: '(Pilih minimal 1)'),
        LayoutBuilder(
          builder: (context, c) => Wrap(spacing: 10, runSpacing: 10, children: [
            for (final o in _opsi)
              SizedBox(
                width: (c.maxWidth - 10) / 2,
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => setState(() {
                    _jenis.contains(o) ? _jenis.remove(o) : _jenis.add(o);
                    _errKategori = null;
                  }),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                    decoration: BoxDecoration(
                      color: _jenis.contains(o) ? kMint : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: _errKategori != null ? Border.all(color: Colors.red.withAlpha(120)) : null,
                    ),
                    child: Row(children: [
                      Icon(_jenis.contains(o) ? Icons.check_box : Icons.check_box_outline_blank, color: kGreen),
                      const SizedBox(width: 8),
                      Expanded(child: Text(o, style: const TextStyle(fontSize: 13))),
                    ]),
                  ),
                ),
              ),
          ]),
        ),
        _error(_errKategori),
      ]);

  Widget _gpsBagian() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [
          Expanded(child: Text('Titik Lokasi GPS', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
          Icon(Icons.gps_fixed, size: 16, color: kGreen),
          Text(' Akurasi Tinggi', style: TextStyle(color: kGreen, fontSize: 12)),
        ]),
        const SizedBox(height: 8),
        InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: _ubahDiPeta,
          child: FakeMap(height: 160, lokasiAnda: false, label: _koordinat(_pos), pins: [MapPin(_pos, aktif: true)]),
        ),
        const SizedBox(height: 8),
        Panel(
          padding: const EdgeInsets.all(10),
          child: Row(children: [
            const Icon(Icons.near_me_outlined, color: kMuted),
            const SizedBox(width: 8),
            const Expanded(child: Text('Tebet, Jakarta Selatan (Radius ±5m)')),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 36), backgroundColor: kMint, foregroundColor: kGreen),
              onPressed: _ubahDiPeta,
              child: const Text('Ubah di Peta'),
            ),
          ]),
        ),
      ]);

  @override
  Widget build(BuildContext context) {
    final kiri = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Panel(color: kMint, child: Text('Bantu komunitas menemukan titik daur ulang baru. Setiap kontribusimu menjaga kelestarian bumi!')),
      gap,
      _fotoBagian(),
      gap,
      _lbl('Nama Lokasi / Bank Sampah *'),
      TextFormField(
        controller: _nama,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        decoration: const InputDecoration(hintText: 'Contoh: Bank Sampah Berkah Mandiri', fillColor: Colors.white),
        validator: (v) => (v == null || v.trim().length < 5) ? 'Nama lokasi wajib diisi lengkap sesuai plang resmi (min. 5 karakter)' : null,
      ),
      gap,
      _kategoriBagian(),
    ]);

    final kanan = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _lbl('Jam Operasional *'),
      Row(children: [_jamBox(true), const SizedBox(width: 10), _jamBox(false)]),
      _error(_errJam),
      const SizedBox(height: 10),
      DropdownButtonFormField<String>(
        initialValue: _hari,
        decoration: const InputDecoration(prefixIcon: Icon(Icons.calendar_today_outlined), fillColor: Colors.white),
        items: _hariOpsi.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
        onChanged: (v) => setState(() => _hari = v!),
      ),
      gap,
      _gpsBagian(),
      gap,
      _lbl('Catatan / Alamat Lengkap *'),
      TextFormField(
        controller: _catatan,
        maxLines: 3,
        maxLength: 200,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        decoration: const InputDecoration(hintText: 'Contoh: Dekat pos ronda RT 04, masuk gang samping masjid.', fillColor: Colors.white),
        validator: (v) => (v == null || v.trim().length < 10) ? 'Alamat minimal 10 karakter' : null,
      ),
      FilledButton.icon(onPressed: _kirim, icon: const Icon(Icons.rocket_launch_outlined), label: const Text('KIRIM DATA LOKASI')),
      const Padding(
        padding: EdgeInsets.only(top: 8),
        child: Center(child: Text('Data akan diverifikasi oleh tim kurator Titik Daur dalam 1x24 jam.', textAlign: TextAlign.center, style: TextStyle(color: kMuted, fontSize: 12))),
      ),
    ]);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lapor', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          ValueListenableBuilder<List<Laporan>>(
            valueListenable: laporanSaya,
            builder: (_, list, __) => IconButton(
              tooltip: 'Laporan Saya',
              onPressed: _laporanSayaSheet,
              icon: Badge(isLabelVisible: list.isNotEmpty, label: Text('${list.length}'), child: const Icon(Icons.assignment_outlined)),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Form(
        key: _key,
        child: AdaptivePage(builder: (wide) => Cols(wide: wide, left: kiri, right: kanan, lf: 1, rf: 1)),
      ),
    );
  }
}