import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'data.dart';
import 'screens/detail_screen.dart';
import 'theme.dart';
import 'aksi.dart';
import 'dart:math' as math;
/// Indeks tab aktif (0 Beranda, 1 Peta, 2 Pesanan, 3 Profil).
final navIndex = ValueNotifier<int>(0);

/// Widget reusable: kartu putih membulat.
class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final Color color;
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.color = Colors.white});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [BoxShadow(color: Color(0x0F000000), blurRadius: 12, offset: Offset(0, 4))],
        ),
        child: child,
      );
}

/// Input jumlah: kolom yang bisa diketik langsung, dilengkapi tombol - dan +.
/// [onChanged] menerima null selama isian belum valid (kosong, bukan angka, atau di luar batas min/max).
class QtyInput extends StatefulWidget {
  final double? value;
  final String unit;
  final double min, max, step;
  final bool desimal;
  final Color fill;
  final ValueChanged<double?> onChanged;
  const QtyInput({
    super.key,
    required this.value,
    required this.onChanged,
    this.unit = 'kg',
    this.min = 1,
    this.max = 999,
    this.step = 1,
    this.desimal = false,
    this.fill = kField,
  });

  @override
  State<QtyInput> createState() => _QtyInputState();
}

class _QtyInputState extends State<QtyInput> {
  late final TextEditingController _c = TextEditingController(text: _fmt(widget.value));
  String? _err;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  String _fmt(double? v) => v == null ? '' : (v % 1 == 0 ? v.toStringAsFixed(0) : v.toStringAsFixed(1));

  /// Baca teks jadi angka (koma dianggap titik, dibulatkan 1 desimal). null kalau bukan angka.
  double? _baca(String teks) {
    final t = teks.trim().replaceAll(',', '.');
    final v = widget.desimal ? double.tryParse(t) : int.tryParse(t)?.toDouble();
    return v == null ? null : (v * 10).round() / 10;
  }

  void _ketik(String teks) {
    final v = _baca(teks);
    String? err;
    if (teks.trim().isEmpty) {
      err = 'Isi jumlah';
    } else if (v == null) {
      err = 'Angka tidak valid';
    } else if (v < widget.min) {
      err = 'Minimal ${_fmt(widget.min)} ${widget.unit}';
    } else if (v > widget.max) {
      err = 'Maksimal ${_fmt(widget.max)} ${widget.unit}';
    }
    setState(() => _err = err);
    widget.onChanged(err == null ? v : null);
  }

  void _ubah(int arah) {
    final saat = widget.value;
    final v = saat == null ? widget.min : (saat + arah * widget.step).clamp(widget.min, widget.max).toDouble();
    _c.text = _fmt(v);
    setState(() => _err = null);
    widget.onChanged(v);
  }

  @override
  void didUpdateWidget(QtyInput old) {
    super.didUpdateWidget(old);
    final v = widget.value;
    if (v != null && v != _baca(_c.text)) _c.text = _fmt(v); // nilai diubah dari luar
  }

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconButton.filledTonal(tooltip: 'Kurangi', onPressed: () => _ubah(-1), icon: const Icon(Icons.remove)),
          SizedBox(
            width: 108,
            child: TextField(
              controller: _c,
              textAlign: TextAlign.center,
              keyboardType: TextInputType.numberWithOptions(decimal: widget.desimal),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(widget.desimal ? r'[0-9.,]' : r'[0-9]')),
                LengthLimitingTextInputFormatter(6),
              ],
              onChanged: _ketik,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              decoration: InputDecoration(
                isDense: true,
                fillColor: widget.fill,
                suffixText: widget.unit,
                errorText: _err,
                errorMaxLines: 2,
                contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
              ),
            ),
          ),
          IconButton.filled(
            tooltip: 'Tambah',
            style: IconButton.styleFrom(backgroundColor: kGreen),
            onPressed: () => _ubah(1),
            icon: const Icon(Icons.add),
          ),
        ],
      );
}

/// Widget reusable: label kecil berwarna.
class Pill extends StatelessWidget {
  final String text;
  final Color bg, fg;
  final IconData? icon;
  const Pill(this.text, {super.key, this.bg = kMint, this.fg = kGreen, this.icon});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 14, color: fg), const SizedBox(width: 4)],
          Flexible(child: Text(text, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg))),
        ]),
      );
}

Pill tagPill(String t) {
  if (t.contains('E-Waste') || t.contains('Minyak')) return Pill(t, bg: kPeach, fg: const Color(0xFF7A4100));
  if (t == 'Plastik' || t == 'Kertas') return Pill(t);
  return Pill(t, bg: kBlue, fg: const Color(0xFF1D3A6B));
}

/// Pengganti foto (belum ada aset gambar).
class IconBox extends StatelessWidget {
  final IconData icon;
  final double size;
  final Color color;
  const IconBox(this.icon, {super.key, this.size = 56, this.color = kMint});

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(14)),
        child: Icon(icon, color: kGreen, size: size * .5),
      );
}


/// Foto dari assets. Kalau file belum ada, tampil ikon.
class FotoBox extends StatelessWidget {
  final String path;
  final double? size, height;
  final double radius;
  const FotoBox(this.path, {super.key, this.size, this.height, this.radius = 14});

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: SizedBox(
          width: size ?? double.infinity,
          height: size ?? height,
          child: Image.asset(
            path,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              color: kMint,
              child: Icon(Icons.storefront, color: kGreen, size: (size ?? 80) * .5),
            ),
          ),
        ),
      );
}

/// Foto profil bulat dari assets/images/profil.png.
/// Foto profil bulat. Memakai foto yang dipilih pengguna (kamera atau galeri); kalau belum ada, tampil ikon.
class AvatarFoto extends StatelessWidget {
  final double radius;
  const AvatarFoto({super.key, this.radius = 16});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Uint8List?>(
        valueListenable: fotoProfil,
        builder: (_, bytes, __) => bytes == null
            ? CircleAvatar(radius: radius, backgroundColor: kMint, child: Icon(Icons.person, size: radius, color: kGreen))
            : ClipOval(child: Image.memory(bytes, width: radius * 2, height: radius * 2, fit: BoxFit.cover)),
      );
}

class SectionHead extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;
  const SectionHead(this.title, {super.key, this.action, this.onAction});

  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: kInk))),
        if (action != null) TextButton(onPressed: onAction, child: Text(action!)),
      ]);
}

/// Deretan chip filter (scroll horizontal).
class ChipBar extends StatelessWidget {
  final List<String> items;
  final String selected;
  final ValueChanged<String> onSelect;
  const ChipBar({super.key, required this.items, required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 44,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: items.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, i) {
            final on = items[i] == selected;
            return FilterChip(
              showCheckmark: false,
              label: Text(items[i], style: TextStyle(color: on ? Colors.white : kInk, fontWeight: FontWeight.w600)),
              selected: on,
              selectedColor: kGreen,
              backgroundColor: Colors.white,
              side: BorderSide.none,
              onSelected: (_) => onSelect(items[i]),
            );
          },
        ),
      );
}

/// Posisi pin tiap lokasi di peta (urutan sama dengan kLokasi), dalam koordinat Alignment -1..1.
const kPosisiPin = [Alignment(-.35, -.30), Alignment(.30, -.55), Alignment(.55, .20), Alignment(-.55, .35)];

/// Satu pin di peta.
class MapPin {
  final Alignment pos;
  final String? label;
  final bool aktif;
  final VoidCallback? onTap;
  const MapPin(this.pos, {this.label, this.aktif = false, this.onTap});
}

/// Peta ilustrasi yang digambar dengan CustomPaint (gedung, taman, sungai, jalan, label).
/// [pins] kosong = tiga pin dekoratif.
/// [interaktif] = peta 1,6x lebih luas dari layar, bisa digeser dan di-zoom.
/// [fokus] = ubah nilainya untuk menggeser peta ke titik tertentu (hanya mode interaktif).
class FakeMap extends StatefulWidget {
  final double? height;
  final String? label;
  final List<MapPin>? pins;
  final bool interaktif;
  final bool lokasiAnda;
  final double radius;
  final (Alignment, int)? fokus;
  final ValueChanged<Alignment>? onPilih; // dipanggil saat peta diketuk (dipakai di layar Lapor)
  const FakeMap({super.key, this.height, this.label, this.pins, this.interaktif = false, this.lokasiAnda = true, this.radius = 16, this.fokus, this.onPilih});

  @override
  State<FakeMap> createState() => _FakeMapState();
}

class _FakeMapState extends State<FakeMap> with TickerProviderStateMixin {
  static const _dunia = 1.6; // luas peta yang bisa digeser = 1,6x layar
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat();
  late final AnimationController _geser = AnimationController(vsync: this, duration: const Duration(milliseconds: 450));
  final _tc = TransformationController();
  Animation<Matrix4>? _anim;
  Size _view = Size.zero;
  bool _awal = false;

  @override
  void initState() {
    super.initState();
    _geser.addListener(() {
      final a = _anim;
      if (a != null) _tc.value = a.value;
    });
  }

  @override
  void dispose() {
    _c.dispose();
    _geser.dispose();
    _tc.dispose();
    super.dispose();
  }

  /// Matriks yang menaruh titik [a] di tengah layar pada skala [s] (tidak keluar dari tepi peta).
  Matrix4 _pusatkan(Alignment a, double s) {
    final w = _view.width * _dunia, h = _view.height * _dunia;
    final px = (a.x + 1) / 2 * w, py = (a.y + 1) / 2 * h;
    final tx = (_view.width / 2 - px * s).clamp(math.min(_view.width - w * s, 0.0), 0.0).toDouble();
    final ty = (_view.height / 2 - py * s).clamp(math.min(_view.height - h * s, 0.0), 0.0).toDouble();
    return Matrix4.identity()
      ..translateByDouble(tx, ty, 0, 1)
      ..scaleByDouble(s, s, s, 1);
  }

  @override
  void didUpdateWidget(FakeMap old) {
    super.didUpdateWidget(old);
    final f = widget.fokus;
    if (widget.interaktif && f != null && f != old.fokus && _view != Size.zero) {
      final s = _tc.value.getMaxScaleOnAxis();
      _anim = Matrix4Tween(begin: _tc.value, end: _pusatkan(f.$1, s)).animate(CurvedAnimation(parent: _geser, curve: Curves.easeInOut));
      _geser
        ..reset()
        ..forward();
    }
  }

  Widget _titikAnda() => AnimatedBuilder(
        animation: _c,
        builder: (_, __) {
          final t = _c.value;
          return Stack(alignment: Alignment.center, children: [
            Container(
              width: 18 + 46 * t,
              height: 18 + 46 * t,
              decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFF1A73E8).withAlpha((70 * (1 - t)).round())),
            ),
            Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                color: const Color(0xFF1A73E8),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 3),
                boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
              ),
            ),
          ]);
        },
      );

  @override
  Widget build(BuildContext context) {
    final pins = [...(widget.pins ?? const [MapPin(Alignment(-.5, -.4)), MapPin(Alignment(.5, -.2)), MapPin(Alignment(-.1, .35))])];
    pins.sort((a, b) => (a.aktif ? 1 : 0) - (b.aktif ? 1 : 0)); // pin aktif digambar paling atas

    Widget isi() {
      final peta = Stack(fit: StackFit.expand, children: [
        const RepaintBoundary(child: CustomPaint(painter: _MapPainter())),
        if (widget.lokasiAnda) Align(alignment: const Alignment(.05, .12), child: _titikAnda()),
        for (final p in pins)
          Align(
            alignment: p.pos,
            child: Transform.translate(offset: Offset(0, -(p.aktif ? 28.0 : 22.0)), child: _PinWidget(p)),
          ),
      ]);
      final pilih = widget.onPilih;
      if (pilih == null) return peta;
      return LayoutBuilder(
        builder: (context, box) => GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTapUp: (d) => pilih(Alignment(d.localPosition.dx / box.maxWidth * 2 - 1, d.localPosition.dy / box.maxHeight * 2 - 1)),
          child: peta,
        ),
      );
    }

    Widget peta;
    if (widget.interaktif) {
      peta = LayoutBuilder(builder: (context, box) {
        _view = Size(box.maxWidth, box.maxHeight);
        if (!_awal) {
          _awal = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _tc.value = _pusatkan(widget.fokus?.$1 ?? const Alignment(.05, .12), 1.0);
          });
        }
        return InteractiveViewer(
          transformationController: _tc,
          constrained: false,
          minScale: 1 / _dunia,
          maxScale: 2.5,
          boundaryMargin: EdgeInsets.zero,
          child: SizedBox(width: _view.width * _dunia, height: _view.height * _dunia, child: isi()),
        );
      });
    } else {
      peta = isi();
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.radius),
      child: SizedBox(
        height: widget.height,
        child: Stack(fit: StackFit.expand, children: [
          peta,
          if (widget.label != null) Align(alignment: const Alignment(0, .8), child: Pill(widget.label!, bg: Colors.white, fg: kInk)),
        ]),
      ),
    );
  }
}

class _PinWidget extends StatelessWidget {
  final MapPin p;
  const _PinWidget(this.p);

  @override
  Widget build(BuildContext context) {
    final w = p.aktif ? 44.0 : 34.0;
    final h = w * 1.28;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: p.onTap,
      child: SizedBox(
        width: w,
        height: h,
        child: Stack(clipBehavior: Clip.none, children: [
          Positioned.fill(child: CustomPaint(painter: _PinPainter(p.aktif ? kGreen : const Color(0xFF3C8D6A)))),
          Positioned(top: w / 2 - 10, left: 0, right: 0, child: const Center(child: Icon(Icons.recycling, size: 20, color: Colors.white))),
          if (p.label != null && p.aktif)
            Positioned(
              bottom: h + 6,
              left: -90,
              right: -90,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 6, offset: Offset(0, 2))],
                  ),
                  child: Text(p.label!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: kInk)),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}

/// Pin berbentuk tetesan: lingkaran + segitiga digabung dengan Path.combine.
class _PinPainter extends CustomPainter {
  final Color color;
  const _PinPainter(this.color);

  @override
  void paint(Canvas canvas, Size s) {
    final r = s.width / 2;
    final path = Path.combine(
      PathOperation.union,
      Path()..addOval(Rect.fromCircle(center: Offset(r, r), radius: r)),
      Path()
        ..moveTo(r - r * .78, r * 1.55)
        ..lineTo(r, s.height)
        ..lineTo(r + r * .78, r * 1.55)
        ..close(),
    );
    canvas.drawPath(path.shift(const Offset(0, 3)), Paint()..color = Colors.black26..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
    canvas.drawPath(path, Paint()..color = color);
    canvas.drawPath(path, Paint()..style = PaintingStyle.stroke..strokeWidth = 2..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _PinPainter old) => old.color != color;
} 

/// Gambar dasar peta: gedung, taman, sungai, jalan, dan nama jalan.
class _MapPainter extends CustomPainter {
  const _MapPainter();

  // x1, y1, x2, y2 (pecahan lebar/tinggi), lebar jalan, nama
  static const _jalan = [
    (0.0, 0.30, 1.0, 0.45, 18.0, 'Jl. Tebet Raya'),
    (0.35, 0.0, 0.45, 1.0, 18.0, 'Jl. Tebet Timur Dalam'),
    (0.80, 0.0, 0.70, 1.0, 13.0, 'Jl. Tebet Barat'),
    (0.0, 0.12, 1.0, 0.20, 8.0, ''),
    (0.17, 0.0, 0.22, 1.0, 8.0, ''),
    (0.58, 0.0, 0.62, 1.0, 8.0, ''),
    (0.0, 0.62, 1.0, 0.56, 9.0, ''),
  ];

  void _teks(Canvas c, String t, Offset pos, double ang, Color col, double size, {bool bold = false}) {
    final tp = TextPainter(
      text: TextSpan(text: t, style: TextStyle(color: col, fontSize: size, fontWeight: bold ? FontWeight.w700 : FontWeight.w500)),
      textDirection: TextDirection.ltr,
    )..layout();
    c.save();
    c.translate(pos.dx, pos.dy);
    c.rotate(ang);
    tp.paint(c, Offset(-tp.width / 2, -tp.height / 2));
    c.restore();
  }

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    canvas.drawRect(Offset.zero & s, Paint()..color = const Color(0xFFEDF1E8));

    // Gedung-gedung kecil sebagai tekstur kota
    final rnd = math.Random(7);
    final gedung = Paint()..color = const Color(0xFFE1E6DA);
    for (double y = 6; y < h; y += 24) {
      for (double x = 6; x < w; x += 24) {
        if (rnd.nextDouble() < .25) continue;
        final bw = 10 + rnd.nextDouble() * 10;
        final bh = 9 + rnd.nextDouble() * 10;
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(x + rnd.nextDouble() * 4, y + rnd.nextDouble() * 4, bw, bh), const Radius.circular(3)),
          gedung,
        );
      }
    }

    // Sungai
    final sungai = Path()
      ..moveTo(-10, h * .92)
      ..cubicTo(w * .30, h * .78, w * .60, h * 1.02, w + 10, h * .82);
    canvas.drawPath(sungai, Paint()..style = PaintingStyle.stroke..strokeWidth = 30..strokeCap = StrokeCap.round..color = const Color(0xFFCFE2F0));
    canvas.drawPath(sungai, Paint()..style = PaintingStyle.stroke..strokeWidth = 22..strokeCap = StrokeCap.round..color = const Color(0xFFB9D6EC));

    // Taman
    void taman(Rect r, String nama) {
      final rr = RRect.fromRectAndRadius(r, const Radius.circular(22));
      canvas.drawRRect(rr, Paint()..color = const Color(0xFFD3E8D0));
      canvas.drawRRect(rr, Paint()..style = PaintingStyle.stroke..strokeWidth = 2..color = const Color(0xFFBFDCBB));
      final tr = math.Random(r.left.toInt());
      final pohon = Paint()..color = const Color(0xFFB4D8B3);
      final n = (r.width * r.height / 1400).clamp(6, 60).toInt();
      for (var i = 0; i < n; i++) {
        canvas.drawCircle(
          Offset(r.left + 10 + tr.nextDouble() * (r.width - 20), r.top + 10 + tr.nextDouble() * (r.height - 20)),
          5 + tr.nextDouble() * 4,
          pohon,
        );
      }
      if (r.width > 90) _teks(canvas, nama, r.center, 0, const Color(0xFF5E8F62), 10.5, bold: true);
    }

    taman(Rect.fromLTWH(w * .62, h * .50, w * .28, h * .22), 'Taman Tebet');
    taman(Rect.fromLTWH(w * .04, h * .40, w * .20, h * .16), 'Taman');

    // Jalan: garis tepi dulu, lalu isi putih (supaya persimpangan menyatu)
    final tepi = Paint()..color = const Color(0xFFD5DAD0)..strokeCap = StrokeCap.round;
    final isi = Paint()..color = Colors.white..strokeCap = StrokeCap.round;
    for (final j in _jalan) {
      canvas.drawLine(Offset(j.$1 * w, j.$2 * h), Offset(j.$3 * w, j.$4 * h), tepi..strokeWidth = j.$5 + 4);
    }
    for (final j in _jalan) {
      canvas.drawLine(Offset(j.$1 * w, j.$2 * h), Offset(j.$3 * w, j.$4 * h), isi..strokeWidth = j.$5);
    }

    // Nama jalan dan sungai (hanya di peta yang cukup besar)
    if (w > 300 && h > 200) {
      for (final j in _jalan) {
        if (j.$6.isEmpty) continue;
        final a = Offset(j.$1 * w, j.$2 * h), b = Offset(j.$3 * w, j.$4 * h);
        var ang = math.atan2(b.dy - a.dy, b.dx - a.dx);
        if (ang > math.pi / 2 || ang < -math.pi / 2) ang += math.pi;
        _teks(canvas, j.$6, Offset.lerp(a, b, .22)!, ang, const Color(0xFF8B9488), 9.5);
      }
      _teks(canvas, 'Sungai', Offset(w * .18, h * .86), -.12, const Color(0xFF6C9BBF), 10);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
/// Kartu lokasi di Beranda.
class LokasiTile extends StatelessWidget {
  final Lokasi l;
  const LokasiTile(this.l, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DetailScreen(lokasi: l))),
          child: Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                FotoBox(l.foto, size: 72),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(l.nama, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: kInk)),
                    const SizedBox(height: 6),
                    Row(children: [
                      const Icon(Icons.place_outlined, size: 16, color: kMuted),
                      Text(' ${l.km} km', style: const TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(width: 10),
                      const Icon(Icons.schedule, size: 16, color: kMuted),
                      Text(' ${l.jam}', style: const TextStyle(color: kMuted)),
                    ]),
                    const SizedBox(height: 6),
                    Row(children: [
                      const Icon(Icons.star, size: 16, color: Colors.amber),
                      Text(' ${l.rating} ', style: const TextStyle(fontWeight: FontWeight.bold)),
                      Text('(${l.ulasan} ulasan)', style: const TextStyle(color: kMuted)),
                    ]),
                  ]),
                ),
                ValueListenableBuilder<Set<String>>(
                  valueListenable: favorit,
                  builder: (ctx, set, _) {
                    final on = set.contains(l.nama);
                    return IconButton(
                      tooltip: on ? 'Hapus dari favorit' : 'Simpan ke favorit',
                      visualDensity: VisualDensity.compact,
                      onPressed: () => toggleFavorit(ctx, l),
                      icon: Icon(on ? Icons.bookmark : Icons.bookmark_border, color: on ? kGreen : kMuted),
                    );
                  },
                ),
              ]),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 6, children: [for (final t in l.tags) tagPill(t)]),
            ]),
          ),
        ),
      );
}