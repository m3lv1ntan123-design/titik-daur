import 'package:flutter/material.dart';
import '../aksi.dart';
import '../responsive.dart';
import '../theme.dart';
import '../widgets.dart';
import 'login_screen.dart';

/// Multi-child layout: Stack, Row, Column, Expanded, Wrap, GridView.
class ProfilScreen extends StatefulWidget {
  const ProfilScreen({super.key});
  @override
  State<ProfilScreen> createState() => _ProfilScreenState();
}

class _ProfilScreenState extends State<ProfilScreen> {
  bool _lihat = true;

  void _info(String t) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

  Widget _stat(IconData i, String v, String u, String t, Color c) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
          child: Column(children: [
            CircleAvatar(backgroundColor: kMint, child: Icon(i, color: kGreen)),
            const SizedBox(height: 8),
            Text(v, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            Text(u, style: const TextStyle(color: kMuted, fontSize: 12), textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Pill(t, bg: c, fg: kInk),
          ]),
        ),
      );

  Widget _aksi(IconData i, String t, String s, VoidCallback f, {bool oranye = false}) => Expanded(
        child: Material(
          color: oranye ? kPeach : Colors.white12,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: f,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
              child: Column(children: [
                Icon(i, color: oranye ? kInk : Colors.white),
                Text(t, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: oranye ? kInk : Colors.white), textAlign: TextAlign.center),
                Text(s, style: TextStyle(fontSize: 10, color: oranye ? kMuted : Colors.white70)),
              ]),
            ),
          ),
        ),
      );

  Widget _baris((String, String, int) e) {
    final minus = e.$3 < 0;
    final ikon = e.$1.startsWith('Tarik')
        ? Icons.logout
        : e.$1.startsWith('Donasi')
            ? Icons.volunteer_activism_outlined
            : e.$1.contains('Truk')
                ? Icons.local_shipping_outlined
                : Icons.storefront;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(children: [
        IconBox(ikon, size: 44, color: minus ? kBlue : kMint),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(e.$1, style: const TextStyle(fontWeight: FontWeight.bold)),
            Text(e.$2, style: const TextStyle(color: kMuted, fontSize: 12)),
          ]),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('${minus ? '-' : '+'}${rp(e.$3)}', style: TextStyle(fontWeight: FontWeight.w800, color: minus ? Colors.red : kGreen)),
          Text(minus ? 'Selesai' : 'Berhasil', style: const TextStyle(color: kMuted, fontSize: 11)),
        ]),
      ]),
    );
  }

  Widget _menu(IconData i, String t, String s, VoidCallback onTap, {Pill? badge, bool merah = false}) => ListTile(
        onTap: onTap,
        contentPadding: EdgeInsets.zero,
        leading: IconBox(i, size: 44, color: merah ? const Color(0xFFFFE0E0) : kField),
        title: Row(children: [
          Flexible(child: Text(t, style: TextStyle(fontWeight: FontWeight.bold, color: merah ? Colors.red : kInk))),
          if (badge != null) ...[const SizedBox(width: 6), badge],
        ]),
        subtitle: Text(s, style: const TextStyle(fontSize: 12)),
        trailing: Icon(Icons.chevron_right, color: merah ? Colors.red : kMuted),
      );

  Widget _voucher() {
    const data = [
      ('Pulsa 10rb', '500 Poin', Icons.phone_android),
      ('Token Listrik', '1.500 Poin', Icons.bolt),
      ('Kupon Sembako', '1.000 Poin', Icons.shopping_basket_outlined),
      ('Tote Bag', '800 Poin', Icons.shopping_bag_outlined),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SectionHead('Tukar Poin Bumi'),
      GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.6,
        children: [
          for (final v in data)
            InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => _info('${v.$1} ditukar dengan ${v.$2} (simulasi)'),
              child: Panel(
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(v.$3, color: kGreen),
                  const SizedBox(height: 4),
                  Text(v.$1, style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text(v.$2, style: const TextStyle(color: kMuted, fontSize: 12)),
                ]),
              ),
            ),
        ],
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final header = Panel(
      child: Column(children: [
        Row(children: [
          Stack(children: [
            AvatarFoto(radius: 38),
            const Positioned(right: 0, bottom: 0, child: CircleAvatar(radius: 11, backgroundColor: kGreen, child: Icon(Icons.verified, size: 14, color: Colors.white))),
          ]),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              ValueListenableBuilder<String>(
                valueListenable: namaPengguna,
                builder: (_, n, __) => Text(n, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              ),
              ValueListenableBuilder<String>(
                valueListenable: lokasiPengguna,
                builder: (_, l, __) => Row(children: [
                  const Icon(Icons.place_outlined, size: 16, color: kMuted),
                  Flexible(child: Text(' $l', style: const TextStyle(color: kMuted))),
                ]),
              ),
              const SizedBox(height: 6),
              ValueListenableBuilder<double>(
                valueListenable: kgTotal,
                builder: (_, v, __) {
                  final lv = infoLevel(v);
                  return Wrap(spacing: 6, runSpacing: 4, children: [
                    Pill('${lv.nama} Lvl ${lv.no}', icon: Icons.emoji_events_outlined),
                    const Pill('Ksatria Plastik', bg: kBlue, fg: kInk),
                  ]);
                },
              ),
            ]),
          ),
          IconButton(onPressed: () => editProfil(context), icon: const Icon(Icons.edit_outlined, color: kGreen)),
        ]),
        const SizedBox(height: 16),
        ValueListenableBuilder<double>(
          valueListenable: kgTotal,
          builder: (_, v, __) {
            final lv = infoLevel(v);
            final target = lv.target;
            return Column(children: [
              Row(children: [
                Expanded(
                  child: Text(
                    target == null ? 'Level tertinggi tercapai (${lv.nama})' : 'Progress ke Level ${lv.no + 1} (${lv.berikut})',
                    style: const TextStyle(fontSize: 12, color: kMuted),
                  ),
                ),
                Text(
                  target == null ? '${kgText(v)} kg' : '${kgText(v)} / ${target.toStringAsFixed(0)} kg',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                ),
              ]),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: target == null ? 1.0 : (v / target).clamp(0.0, 1.0).toDouble(),
                  minHeight: 10,
                  color: kGreen,
                  backgroundColor: kField,
                ),
              ),
            ]);
          },
        ),
      ]),
    );

    final dampak = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SectionHead('Dampak Nyata Anda', action: 'Akumulasi'),
      ListenableBuilder(
        listenable: Listenable.merge([kgTotal, kgBulanIni]),
        builder: (_, __) {
          final t = kgTotal.value;
          final co2 = t * 0.4084; // angka awal sama dengan desain (142.5 kg = 58.2 kg CO₂)
          return Row(children: [
            _stat(Icons.recycling, kgText(t), 'kg Terdaur', '+${kgRingkas(kgBulanIni.value)}kg bln ini', kMint),
            const SizedBox(width: 10),
            _stat(Icons.eco_outlined, co2.toStringAsFixed(1), 'kg CO₂ Dicegah', 'Setara ${(co2 * 0.4124).round()}L BBM', kMint),
            const SizedBox(width: 10),
            _stat(Icons.park_outlined, '${(t / 20).floor()}', 'Pohon Selamat', 'Kardus & Kertas', kPeach),
          ]);
        },
      ),
    ]);

    final dompetKartu = Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: kGreen, borderRadius: BorderRadius.circular(24)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [
          Icon(Icons.account_balance_wallet_outlined, color: Colors.white70, size: 18),
          Text('  DOMPET HIJAU', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold, fontSize: 12)),
          Spacer(),
          Pill('Bank Sampah Aktif', bg: Colors.white24, fg: Colors.white),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          ValueListenableBuilder<int>(
            valueListenable: dompet,
            builder: (_, v, __) => Text(_lihat ? rp(v) : 'Rp •••••••', style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800)),
          ),
          IconButton(onPressed: () => setState(() => _lihat = !_lihat), icon: Icon(_lihat ? Icons.visibility_outlined : Icons.visibility_off_outlined, color: Colors.white70)),
        ]),
        const Text('Saldo dapat dicairkan instan atau didonasikan', style: TextStyle(color: Colors.white70, fontSize: 12)),
        const SizedBox(height: 14),
        Row(children: [
          _aksi(Icons.payments_outlined, 'Tarik e-Wallet', 'GoPay / OVO', () => tarikSaldo(context, sumber: dompet, tujuan: 'GoPay')),
          const SizedBox(width: 8),
          _aksi(Icons.account_balance_outlined, 'Transfer Bank', 'BCA, Mandiri, BRI', () => tarikSaldo(context, sumber: dompet, tujuan: 'Transfer Bank')),
          const SizedBox(width: 8),
          _aksi(Icons.volunteer_activism_outlined, 'Donasikan', 'Bibit Pohon', () => donasi(context, dompet), oranye: true),
        ]),
      ]),
    );

    final riwayatBox = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionHead('Riwayat Transaksi', action: 'Lihat Semua', onAction: () => tampilRiwayat(context)),
      Panel(
        child: ValueListenableBuilder<List<(String, String, int)>>(
          valueListenable: riwayat,
          builder: (_, list, __) => Column(children: [
            for (var i = 0; i < list.length && i < 3; i++) ...[
              if (i > 0) const Divider(),
              _baris(list[i]),
            ],
          ]),
        ),
      ),
    ]);

    final akun = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SectionHead('Preferensi & Akun'),
      Panel(
        child: Column(children: [
          ValueListenableBuilder<Set<String>>(
            valueListenable: favorit,
            builder: (_, s, __) => _menu(
              Icons.bookmark_border,
              'Lokasi Tersimpan (Favorite)',
              s.isEmpty ? 'Belum ada lokasi tersimpan' : '${s.length} Bank Sampah langganan',
              () => lokasiTersimpan(context),
            ),
          ),
          _menu(Icons.workspace_premium_outlined, 'Sertifikat Kontribusi Lingkungan', 'Unduh sertifikat PDF resmi DLH', () => sertifikat(context), badge: const Pill('Baru', bg: kPeach, fg: Color(0xFF7A4100))),
          _menu(Icons.school_outlined, 'Pusat Bantuan & Edukasi Daur Ulang', 'Katalog harga pilah & tips kompos', () => pusatBantuan(context)),
          _menu(Icons.tune, 'Pengaturan Akun', 'Keamanan PIN, notifikasi WhatsApp', () => pengaturanAkun(context)),
          _menu(Icons.logout, 'Keluar', 'Keluar dari perangkat ini', () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen())), merah: true),
        ]),
      ),
    ]);

    final komunitas = Panel(
      color: kMint,
      child: Row(children: [
        const CircleAvatar(backgroundColor: kGreen, child: Icon(Icons.groups_outlined, color: Colors.white)),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Komunitas Daur Tebet Timur', style: TextStyle(fontWeight: FontWeight.bold)),
            Text('420 warga telah menyetor minggu ini', style: TextStyle(fontSize: 12)),
          ]),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
          onPressed: () => _info('Kamu bergabung dengan Komunitas Daur Tebet Timur'),
          child: const Text('Gabung'),
        ),
      ]),
    );

    return AdaptivePage(
      builder: (wide) => Cols(
        wide: wide,
        left: Column(children: [header, gap, dampak, gap, dompetKartu, gap, riwayatBox]),
        right: Column(children: [_voucher(), gap, akun, gap, komunitas]),
      ),
    );
  }
}