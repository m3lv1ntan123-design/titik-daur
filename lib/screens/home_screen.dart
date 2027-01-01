import 'dart:async';
import 'package:flutter/material.dart';
import '../aksi.dart';
import '../data.dart';
import '../responsive.dart';
import '../theme.dart';
import '../widgets.dart';

/// Multi-child layout: Column, Row, Expanded, Stack, ListView, PageView (carousel), Wrap.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _f = 'Semua', _q = '';
  String _urut = 'Jarak terdekat';
  double _maxKm = 5;
  double _minRating = 0;
  final _pc = PageController(viewportFraction: 0.92);
  int _hal = 0;
  Timer? _timer;

  static const _dataTips = [
    ('Pilah dari rumah', 'Pisahkan plastik, kertas, dan logam sebelum disetor.', Icons.category_outlined),
    ('Bersihkan dulu', 'Botol dan kaleng dibilas agar harga setornya lebih tinggi.', Icons.water_drop_outlined),
    ('Lipat kardus', 'Kardus yang dilipat rapi lebih mudah ditimbang dan diangkut.', Icons.inventory_2_outlined),
    ('Minyak jelantah', 'Simpan di jeriken tertutup, jangan dibuang ke saluran air.', Icons.oil_barrel_outlined),
  ];

  @override
  void initState() {
    super.initState();
    // Carousel bergeser otomatis tiap 5 detik
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!_pc.hasClients) return;
      final next = (_hal + 1) % _dataTips.length;
      _pc.animateToPage(next, duration: const Duration(milliseconds: 400), curve: Curves.easeInOut);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pc.dispose();
    super.dispose();
  }

  List<Lokasi> get _hasil {
    final r = kLokasi
        .where((l) => _f == 'Semua' || l.tags.any((t) => t.contains(_f)))
        .where((l) => l.nama.toLowerCase().contains(_q.toLowerCase()))
        .where((l) => l.km <= _maxKm && l.rating >= _minRating)
        .toList();
    if (_urut == 'Rating tertinggi') {
      r.sort((a, b) => b.rating.compareTo(a.rating));
    } else if (_urut == 'Ulasan terbanyak') {
      r.sort((a, b) => b.ulasan.compareTo(a.ulasan));
    } else {
      r.sort((a, b) => a.km.compareTo(b.km));
    }
    return r;
  }

  bool get _filterAktif => _urut != 'Jarak terdekat' || _maxKm < 5 || _minRating > 0;

  void _bukaFilter() {
    var urut = _urut;
    var maxKm = _maxKm;
    var minRating = _minRating;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (_) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Filter Lokasi', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            const Text('Urutkan', style: TextStyle(fontWeight: FontWeight.bold)),
            Wrap(spacing: 8, children: [
              for (final u in ['Jarak terdekat', 'Rating tertinggi', 'Ulasan terbanyak'])
                ChoiceChip(label: Text(u), selected: urut == u, selectedColor: kMint, onSelected: (_) => setS(() => urut = u)),
            ]),
            const SizedBox(height: 16),
            Text('Jarak maksimal: ${maxKm.toStringAsFixed(1)} km', style: const TextStyle(fontWeight: FontWeight.bold)),
            Slider(value: maxKm, min: 1, max: 5, divisions: 8, activeColor: kGreen, onChanged: (v) => setS(() => maxKm = v)),
            const Text('Rating minimal', style: TextStyle(fontWeight: FontWeight.bold)),
            Wrap(spacing: 8, children: [
              for (final r in [0.0, 4.7, 4.8, 4.9])
                ChoiceChip(label: Text(r == 0 ? 'Semua' : '$r+'), selected: minRating == r, selectedColor: kMint, onSelected: (_) => setS(() => minRating = r)),
            ]),
            const SizedBox(height: 20),
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => setS(() {
                    urut = 'Jarak terdekat';
                    maxKm = 5;
                    minRating = 0;
                  }),
                  child: const Text('Reset'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: () {
                    setState(() {
                      _urut = urut;
                      _maxKm = maxKm;
                      _minRating = minRating;
                    });
                    Navigator.pop(ctx);
                  },
                  child: const Text('Terapkan'),
                ),
              ),
            ]),
          ]),
        ),
      ),
    );
  }

  Widget _saldo() => Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [kGreen, Color(0xFF0B7A55)], begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Stack(children: [
          Positioned(
            right: -40,
            top: -40,
            child: Container(width: 160, height: 160, decoration: const BoxDecoration(color: Color(0x14FFFFFF), shape: BoxShape.circle)),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Saldo Tabungan Bank Sampah', style: TextStyle(color: Colors.white70)),
                    const SizedBox(height: 4),
                    ValueListenableBuilder<int>(
                      valueListenable: saldo,
                      builder: (_, v, __) => Text(rp(v), style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800)),
                    ),
                  ]),
                ),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(12)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Total Daur Ulang', style: TextStyle(color: Colors.white70, fontSize: 11)),
                    ValueListenableBuilder<double>(
                      valueListenable: kgTabungan,
                      builder: (_, v, __) => Text('${kgText(v)} kg', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                    ),
                  ]),
                ),
              ]),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: kInk),
                    onPressed: () => tarikSaldo(context),
                    icon: const Icon(Icons.payments_outlined),
                    label: const Text('Tarik Saldo'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: Colors.white24),
                    onPressed: () => tampilRiwayat(context),
                    icon: const Icon(Icons.history),
                    label: const Text('Riwayat'),
                  ),
                ),
              ]),
            ]),
          ),
        ]),
      );

  /// Satu kotak angka ringkas di dasbor.
  Widget _stat(IconData i, String label, Widget nilai) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          decoration: BoxDecoration(color: kField, borderRadius: BorderRadius.circular(16)),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            CircleAvatar(radius: 16, backgroundColor: kMint, child: Icon(i, size: 18, color: kGreen)),
            const SizedBox(height: 6),
            nilai,
            Text(label, textAlign: TextAlign.center, style: const TextStyle(color: kMuted, fontSize: 12)),
          ]),
        ),
      );

  /// Ringkasan dasbor: Poin Bumi, kg terdaur bulan ini, pesanan penjemputan yang masih aktif.
  Widget _ringkasan() {
    const angkaBesar = TextStyle(fontWeight: FontWeight.w800, fontSize: 18);
    const g = SizedBox(width: 10);
    return Panel(
      padding: const EdgeInsets.all(12),
      child: Row(children: [
        _stat(
          Icons.monetization_on_outlined,
          'Poin Bumi',
          ValueListenableBuilder<int>(valueListenable: poinBumi, builder: (_, v, __) => Text(angka(v), style: angkaBesar)),
        ),
        g,
        _stat(
          Icons.recycling,
          'Terdaur bulan ini',
          ValueListenableBuilder<double>(valueListenable: kgBulanIni, builder: (_, v, __) => Text('${kgRingkas(v)} kg', style: angkaBesar)),
        ),
        g,
        _stat(
          Icons.local_shipping_outlined,
          'Pesanan aktif',
          ValueListenableBuilder<List<Pesanan>>(
            valueListenable: pesananList,
            builder: (_, l, __) => Text('${l.where((p) => p.status < 2).length}', style: angkaBesar),
          ),
        ),
      ]),
    );
  }

  Widget _peta(bool wide) => Panel(
        padding: EdgeInsets.zero,
        child: Column(children: [
          FakeMap(height: wide ? 200 : 170, label: 'Lokasi Anda'),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              const Icon(Icons.explore_outlined, color: kGreen),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('4 Titik Pengumpulan Terdeteksi', style: const TextStyle(fontWeight: FontWeight.bold)),
                  const Text('Di sekitar area radius 5 km', style: TextStyle(color: kMuted, fontSize: 12)),
                ]),
              ),
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(0, 40), backgroundColor: kBlue, foregroundColor: kGreen),
                onPressed: () => navIndex.value = 1,
                child: const Text('Lihat Peta'),
              ),
            ]),
          ),
        ]),
      );

  Widget _tipsCarousel() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SectionHead('Tips Pilah Sampah'),
        SizedBox(
          height: 110,
          child: PageView.builder(
            controller: _pc,
            itemCount: _dataTips.length,
            onPageChanged: (i) => setState(() => _hal = i),
            itemBuilder: (_, i) {
              final t = _dataTips[i];
              return Padding(
                padding: const EdgeInsets.only(right: 10),
                child: Panel(
                  color: i.isEven ? kMint : kPeach,
                  child: Row(children: [
                    IconBox(t.$3, color: Colors.white),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(t.$1, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        Text(t.$2, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
                      ]),
                    ),
                  ]),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (var i = 0; i < _dataTips.length; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: _hal == i ? 18 : 6,
              height: 6,
              decoration: BoxDecoration(color: _hal == i ? kGreen : Colors.black26, borderRadius: BorderRadius.circular(3)),
            ),
        ]),
      ]);

  Widget _promo() => Panel(
        color: kField,
        child: Row(children: [
          const IconBox(Icons.local_shipping_outlined, color: kPeach),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Punya sampah menumpuk?', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              Text('Pesan penjemputan langsung ke rumah Anda!', style: TextStyle(color: kMuted)),
            ]),
          ),
          const SizedBox(width: 10),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () => navIndex.value = 2,
            child: const Text('Panggil Truk'),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final hasil = _hasil;
    return AdaptivePage(
      builder: (wide) {
        final sapa = Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              ValueListenableBuilder<String>(
                valueListenable: namaPengguna,
                builder: (_, n, __) => Text('Halo, ${n.split(' ').first}! 🌱', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: kInk)),
              ),
              const Text('Siap berkontribusi untuk bumi hari ini?', style: TextStyle(color: kMuted)),
            ]),
          ),
          ValueListenableBuilder<double>(
            valueListenable: kgTotal,
            builder: (_, v, __) {
              final lv = infoLevel(v);
              return Pill('${lv.nama} Lvl ${lv.no}', icon: Icons.workspace_premium_outlined);
            },
          ),
        ]);

        final hero = wide
            ? SizedBox(
                height: 196,
                child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Expanded(flex: 3, child: _saldo()),
                  const SizedBox(width: 24),
                  Expanded(flex: 2, child: _ringkasan()),
                ]),
              )
            : Column(children: [_saldo(), gap, _ringkasan()]);

        final cari = Column(children: [
          Row(children: [
            Expanded(
              child: TextField(
                onChanged: (v) => setState(() => _q = v),
                decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Cari lokasi bank sampah terdekat...', fillColor: Colors.white),
              ),
            ),
            const SizedBox(width: 10),
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: _bukaFilter,
              child: Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: _filterAktif ? kMint : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: _filterAktif ? Border.all(color: kGreen) : null,
                ),
                child: const Icon(Icons.tune),
              ),
            ),
          ]),
          gap,
          ChipBar(items: kKategori, selected: _f, onSelect: (v) => setState(() => _f = v)),
        ]);

        final daftar = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SectionHead(
            'Lokasi Terdekat (${hasil.length})',
            action: 'Lihat Semua',
            onAction: () => setState(() {
              _f = 'Semua';
              _q = '';
              _urut = 'Jarak terdekat';
              _maxKm = 5;
              _minRating = 0;
            }),
          ),
          if (hasil.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('Lokasi tidak ditemukan'))),
          for (final l in hasil) LokasiTile(l),
        ]);

        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          sapa,
          gap,
          hero,
          gap,
          wide
              ? Cols(
                  wide: true,
                  left: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [cari, gap, daftar]),
                  right: Column(children: [_peta(true), gap, _tipsCarousel(), gap, _promo()]),
                )
              : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  cari,
                  gap,
                  _peta(false),
                  gap,
                  _tipsCarousel(),
                  gap,
                  daftar,
                  _promo(),
                ]),
        ]);
      },
    );
  }
}