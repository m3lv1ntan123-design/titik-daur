import 'package:flutter/material.dart';
import '../aksi.dart';
import '../responsive.dart';
import '../theme.dart';
import '../widgets.dart';

/// Multi-child layout: Stack, Row, Column, Expanded, Wrap, GridView.
class ProfilScreen extends StatefulWidget {
  const ProfilScreen({super.key});
  @override
  State<ProfilScreen> createState() => _ProfilScreenState();
}

class _ProfilScreenState extends State<ProfilScreen> {
  bool _lihat = true;

  Widget _stat(IconData i, String v, String u, String t, Color c) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
          child: Column(mainAxisAlignment: MainAxisAlignment.start, children: [
            CircleAvatar(backgroundColor: kMint, child: Icon(i, color: kGreen)),
            const SizedBox(height: 8),
            Text(v, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            Text(
              u,
              textAlign: TextAlign.center,
              style: const TextStyle(color: kMuted, fontSize: 12, height: 1.3),
              strutStyle: const StrutStyle(fontSize: 12, height: 1.3, forceStrutHeight: true),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(20)),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(t, maxLines: 1, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: kInk)),
              ),
            ),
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

  Widget _poinCard() => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFFFFE9B8), Color(0xFFFFD27A)], begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const CircleAvatar(radius: 22, backgroundColor: Colors.white, child: Icon(Icons.monetization_on, color: Color(0xFFE0A100), size: 30)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Poin Bumi Kamu', style: TextStyle(fontSize: 12, color: Color(0xFF6B5200))),
                ValueListenableBuilder<int>(
                  valueListenable: poinBumi,
                  builder: (_, p, __) => Text('${angka(p)} Poin', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: kInk)),
                ),
              ]),
            ),
          ]),
          const SizedBox(height: 10),
          const Text('Dapatkan poin dari setor sampah dan penjemputan. Tukar dengan voucher di bawah.', style: TextStyle(fontSize: 12, color: Color(0xFF6B5200))),
          const SizedBox(height: 12),
          ValueListenableBuilder<List<VoucherMilik>>(
            valueListenable: voucherSaya,
            builder: (_, l, __) => OutlinedButton.icon(
              style: OutlinedButton.styleFrom(backgroundColor: Colors.white, minimumSize: const Size.fromHeight(44)),
              onPressed: () => voucherSayaSheet(context),
              icon: const Icon(Icons.confirmation_number_outlined, color: kGreen),
              label: Text(l.isEmpty ? 'Voucher Saya' : 'Voucher Saya (${l.length})'),
            ),
          ),
        ]),
      );

  Widget _voucherTile(Voucher v, bool cukup) => Panel(
        padding: const EdgeInsets.all(12),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(v.ikon, color: cukup ? kGreen : kMuted),
          const SizedBox(height: 4),
          Text(v.nama, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold)),
          Text('${angka(v.biaya)} Poin', style: const TextStyle(color: kMuted, fontSize: 12)),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 36),
                backgroundColor: cukup ? kGreen : kField,
                foregroundColor: cukup ? Colors.white : kMuted,
                textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
              onPressed: () => tukarVoucher(context, v),
              child: Text(cukup ? 'Tukar' : 'Poin kurang'),
            ),
          ),
        ]),
      );

  Widget _rincian() {
    const daftar = [
      ('Plastik', Icons.local_drink_outlined, 'kg'),
      ('Kertas & Kardus', Icons.inventory_2_outlined, 'kg'),
      ('Logam', Icons.hardware, 'kg'),
      ('Kaca', Icons.wine_bar_outlined, 'kg'),
      ('E-Waste', Icons.devices_other, 'kg'),
      ('Minyak Jelantah', Icons.oil_barrel_outlined, 'L'),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SectionHead('Rincian Daur Ulang'),
      Panel(
        child: ValueListenableBuilder<Map<String, double>>(
          valueListenable: rincianDaur,
          builder: (_, m, __) {
            // untuk panjang bar, minyak dikonversi ke kg supaya sebanding
            double kgEk(String k) => keKg(m[k] ?? 0, k == 'Minyak Jelantah' ? 'liter' : 'kg');
            var maks = 0.0;
            for (final d in daftar) {
              if (kgEk(d.$1) > maks) maks = kgEk(d.$1);
            }
            return Column(children: [
              if (maks == 0)
                const Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: Text('Belum ada setoran. Setor sampah untuk melihat rinciannya.', style: TextStyle(color: kMuted, fontSize: 12)),
                ),
              for (var i = 0; i < daftar.length; i++) ...[
                if (i > 0) const Divider(height: 1),
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => detailDaur(context, daftar[i].$1),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Column(children: [
                      Row(children: [
                        IconBox(daftar[i].$2, size: 40),
                        const SizedBox(width: 12),
                        Expanded(child: Text(daftar[i].$1, style: const TextStyle(fontWeight: FontWeight.bold))),
                        Text(
                          '${kgRingkas(m[daftar[i].$1] ?? 0)} ${daftar[i].$3}',
                          style: TextStyle(fontWeight: FontWeight.w800, color: (m[daftar[i].$1] ?? 0) > 0 ? kGreen : kMuted),
                        ),
                        const Icon(Icons.chevron_right, color: kMuted),
                      ]),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: maks == 0 ? 0 : kgEk(daftar[i].$1) / maks,
                          minHeight: 6,
                          color: kGreen,
                          backgroundColor: kField,
                        ),
                      ),
                    ]),
                  ),
                ),
              ],
            ]);
          },
        ),
      ),
    ]);
  }
  
  Widget _voucher() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SectionHead('Tukar Poin Bumi'),
        _poinCard(),
        const SizedBox(height: 12),
        ValueListenableBuilder<int>(
          valueListenable: poinBumi,
          builder: (_, poin, __) => GridView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 10, crossAxisSpacing: 10, mainAxisExtent: 158),
            children: [for (final v in daftarVoucher) _voucherTile(v, poin >= v.biaya)],
          ),
        ),
      ]);

  @override
  Widget build(BuildContext context) {
    final header = Panel(
      child: Column(children: [
        Row(children: [
          InkWell(
            customBorder: const CircleBorder(),
            onTap: () => gantiFotoProfil(context),
            child: Stack(children: [
              AvatarFoto(radius: 38),
              const Positioned(right: 0, bottom: 0, child: CircleAvatar(radius: 11, backgroundColor: kGreen, child: Icon(Icons.verified, size: 14, color: Colors.white))),
              const Positioned(left: 0, bottom: 0, child: CircleAvatar(radius: 11, backgroundColor: Colors.white, child: Icon(Icons.photo_camera, size: 14, color: kGreen))),
            ]),
          ),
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
        listenable: Listenable.merge([kgTotal, kgBulanIni, rincianDaur]),
        builder: (_, __) {
          final t = kgTotal.value;
          final co2 = hitungCo2(rincianDaur.value);
          return IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              _stat(Icons.recycling, kgText(t), 'kg Terdaur', '+${kgRingkas(kgBulanIni.value)} kg bln ini', kMint),
              const SizedBox(width: 10),
              _stat(Icons.eco_outlined, co2.toStringAsFixed(1), 'kg CO₂ Dicegah', '≈ ${(co2 * 0.4124).round()} L BBM', kMint),
              const SizedBox(width: 10),
              _stat(Icons.park_outlined, '${(co2 / 21).floor()}', 'Pohon Selamat', 'Dari Kertas', kPeach),            ]),
          );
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
            valueListenable: saldo,
            builder: (_, v, __) => Text(_lihat ? rp(v) : 'Rp •••••••', style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800)),
          ),
          IconButton(onPressed: () => setState(() => _lihat = !_lihat), icon: Icon(_lihat ? Icons.visibility_outlined : Icons.visibility_off_outlined, color: Colors.white70)),
        ]),
        const Text('Saldo dapat dicairkan instan atau didonasikan', style: TextStyle(color: Colors.white70, fontSize: 12)),
        const SizedBox(height: 14),
        Row(children: [
          _aksi(Icons.payments_outlined, 'Tarik e-Wallet', 'GoPay / OVO', () => tarikSaldo(context, tujuan: 'GoPay')),
          const SizedBox(width: 8),
          _aksi(Icons.account_balance_outlined, 'Transfer Bank', 'BCA, Mandiri, BRI', () => tarikSaldo(context, tujuan: 'Transfer Bank')),
          const SizedBox(width: 8),
          _aksi(Icons.volunteer_activism_outlined, 'Donasikan', 'Bibit Pohon', () => donasi(context), oranye: true),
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
          _menu(Icons.logout, 'Keluar', 'Keluar dari perangkat ini', () => keluar(Navigator.of(context)), merah: true),
        ]),
      ),
    ]);

    return AdaptivePage(
      builder: (wide) => Cols(
        wide: wide,
        left: Column(children: [header, gap, dampak, gap, _rincian(), gap, dompetKartu, gap, riwayatBox]),
        right: Column(children: [_voucher(), gap, akun]),
      ),
    );
  }
}