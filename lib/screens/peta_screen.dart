import 'package:flutter/material.dart';
import '../aksi.dart';
import '../data.dart';
import '../responsive.dart';
import '../theme.dart';
import '../widgets.dart';
import 'detail_screen.dart';

/// Responsive: HP = peta penuh + panel yang bisa ditarik, laptop = peta kiri + daftar kanan.
class PetaScreen extends StatefulWidget {
  const PetaScreen({super.key});
  @override
  State<PetaScreen> createState() => _PetaScreenState();
}

class _PetaScreenState extends State<PetaScreen> {
  String _f = 'Semua', _q = '';
  Lokasi? _pilih; // lokasi yang sedang dipilih
  (Alignment, int)? _fokus; // titik yang harus dipusatkan di peta
  int _fokusId = 0;
  double _ext = .46; // tinggi panel (pecahan layar) di HP
  final _cari = TextEditingController();
  final _sc = DraggableScrollableController();
  final _keys = <String, GlobalKey>{};

  @override
  void dispose() {
    _cari.dispose();
    _sc.dispose();
    super.dispose();
  }

  void _info(String t) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

  /// Pilih lokasi dan geser peta ke pin-nya.
  void _pilihKartu(Lokasi l) => setState(() {
        _pilih = l;
        _fokus = (kPosisiPin[kLokasi.indexOf(l) % kPosisiPin.length], ++_fokusId);
      });

  /// Dari pin: pilih lokasi, buka panel kalau terlipat, lalu gulir daftar ke kartunya.
  void _pilihPin(Lokasi l) {
    _pilihKartu(l);
    if (_sc.isAttached && _ext < .3) _sc.animateTo(.46, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _keys[l.nama]?.currentContext;
      if (ctx != null) Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 300), alignment: .05);
    });
  }

  Widget _cariBar() => Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 8)],
        ),
        child: TextField(
          controller: _cari,
          textInputAction: TextInputAction.search,
          onChanged: (v) => setState(() => _q = v),
          decoration: InputDecoration(
            hintText: 'Cari bank sampah sekitar Tebet',
            fillColor: Colors.white,
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _q.isEmpty
                ? IconButton(
                    tooltip: 'Pencarian suara',
                    icon: const Icon(Icons.mic_none, color: kGreen),
                    onPressed: () => _info('Pencarian suara belum tersedia di versi ini'),
                  )
                : IconButton(
                    tooltip: 'Hapus pencarian',
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      _cari.clear();
                      setState(() => _q = '');
                    },
                  ),
          ),
        ),
      );

  Widget _peta(List<MapPin> pins) {
    final semua = 'Semua (${kLokasi.length})';
    return Stack(children: [
      Positioned.fill(child: FakeMap(interaktif: true, radius: 0, pins: pins, fokus: _fokus)),
      Positioned(
        top: 12, left: 16, right: 16,
        child: Column(children: [
          _cariBar(),
          const SizedBox(height: 10),
          ChipBar(
            items: [semua, 'Plastik', 'E-Waste', 'Kertas'],
            selected: _f == 'Semua' ? semua : _f,
            onSelect: (v) => setState(() => _f = v == semua ? 'Semua' : v),
          ),
        ]),
      ),
    ]);
  }

  Widget _tombolPeta() => Column(children: [
        FloatingActionButton.extended(
          heroTag: 'ai', backgroundColor: kGreen, foregroundColor: Colors.white,
          onPressed: () => _info('Deteksi AI akan hadir di versi berikutnya'),
          icon: const Icon(Icons.photo_camera_outlined), label: const Text('Deteksi AI'),
        ),
        const SizedBox(height: 10),
        FloatingActionButton.small(
          heroTag: 'gps', backgroundColor: Colors.white,
          onPressed: () => _info('Lokasi Anda: Tebet, Jakarta Selatan'),
          child: const Icon(Icons.my_location, color: kGreen),
        ),
      ]);

  Widget _kartu(Lokasi l, bool aktif) => Padding(
        key: _keys.putIfAbsent(l.nama, () => GlobalKey()),
        padding: const EdgeInsets.only(bottom: 12),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _pilihKartu(l),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: aktif ? kGreen : Colors.black12, width: aktif ? 1.5 : 1),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Pill(l.nama.contains('Bank Sampah') ? 'BANK SAMPAH' : 'DROP BOX & TPS 3R'),
                const SizedBox(width: 8),
                const Icon(Icons.star, size: 14, color: Colors.amber),
                Text(' ${l.rating} (${l.ulasan})', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                const Spacer(),
                Text('${l.km} km', style: const TextStyle(color: kMuted)),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                FotoBox(l.foto, size: 64),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(l.nama, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    Text(l.alamat, style: const TextStyle(color: kMuted, fontSize: 13)),
                    Text('Buka ${l.jam}', style: const TextStyle(fontSize: 13)),
                  ]),
                ),
              ]),
              const SizedBox(height: 10),
              Wrap(spacing: 6, runSpacing: 6, children: [for (final t in l.tags) tagPill(t)]),
              if (aktif) ...[
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(backgroundColor: kBlue, foregroundColor: kGreen),
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DetailScreen(lokasi: l))),
                      icon: const Icon(Icons.info_outline), label: const Text('Detail Unit'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => bukaRute(context, l),
                      icon: const Icon(Icons.directions), label: const Text('Pandu Rute'),
                    ),
                  ),
                ]),
              ],
            ]),
          ),
        ),
      );

  /// Isi panel daftar lokasi. [controller] dipakai di HP supaya panel bisa ditarik.
  Widget _sheet(List<Lokasi> data, Lokasi? aktif, {required bool wide, ScrollController? controller}) {
    return Container(
      decoration: BoxDecoration(
        color: kBg,
        borderRadius: wide ? null : const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 16)],
      ),
      child: ListView(controller: controller, padding: const EdgeInsets.all(16), children: [
        if (!wide)
          Center(child: Container(width: 44, height: 5, margin: const EdgeInsets.only(bottom: 12), decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(3)))),
        Text('${data.length} Bank Sampah Ditemukan', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        Text(_q.trim().isEmpty ? 'Dalam radius 2.5 km dari posisi Anda' : 'Hasil pencarian "${_q.trim()}"', style: const TextStyle(color: kMuted)),
        gap,
        if (data.isEmpty)
          Panel(
            child: Column(children: [
              const Icon(Icons.search_off, size: 40, color: kMuted),
              const SizedBox(height: 8),
              const Text('Tidak ada lokasi yang cocok', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              const Text('Coba kata kunci lain atau ganti filter jenis sampah.', textAlign: TextAlign.center, style: TextStyle(color: kMuted)),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () {
                  _cari.clear();
                  setState(() {
                    _q = '';
                    _f = 'Semua';
                  });
                },
                child: const Text('Reset pencarian'),
              ),
            ]),
          ),
        for (final l in data) _kartu(l, l == aktif),
        gap,
        Panel(color: kMint, child: const Text('Bawa sampah terpilah dan bersih untuk mendapatkan koin reward daur ulang maksimal.')),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final q = _q.trim().toLowerCase();
    final data = kLokasi
        .where((l) => _f == 'Semua' || l.tags.any((t) => t.contains(_f)))
        .where((l) => q.isEmpty || l.nama.toLowerCase().contains(q) || l.alamat.toLowerCase().contains(q) || l.tags.any((t) => t.toLowerCase().contains(q)))
        .toList()
      ..sort((a, b) => a.km.compareTo(b.km));
    final aktif = (_pilih != null && data.contains(_pilih)) ? _pilih : (data.isEmpty ? null : data.first);
    final pins = [
      for (final l in data)
        MapPin(
          kPosisiPin[kLokasi.indexOf(l) % kPosisiPin.length],
          label: l.nama,
          aktif: l == aktif,
          onTap: () => _pilihPin(l),
        ),
    ];

    return LayoutBuilder(builder: (context, c) {
      if (c.maxWidth >= kWide) {
        return Row(children: [
          Expanded(
            child: Stack(children: [
              Positioned.fill(child: _peta(pins)),
              Positioned(right: 16, bottom: 24, child: _tombolPeta()),
            ]),
          ),
          SizedBox(width: 400, child: _sheet(data, aktif, wide: true)),
        ]);
      }
      final h = c.maxHeight;
      return Stack(children: [
        Positioned.fill(child: _peta(pins)),
        if (_ext < .72) Positioned(right: 16, bottom: h * _ext + 16, child: _tombolPeta()),
        NotificationListener<DraggableScrollableNotification>(
          onNotification: (n) {
            setState(() => _ext = n.extent);
            return false;
          },
          child: DraggableScrollableSheet(
            controller: _sc,
            initialChildSize: .46,
            minChildSize: .13,
            maxChildSize: .92,
            snap: true,
            snapSizes: const [.13, .46, .92],
            builder: (context, scroll) => _sheet(data, aktif, wide: false, controller: scroll),
          ),
        ),
      ]);
    });
  }
}