/// Model + data contoh (dummy). Belum memakai database/serve
import 'package:flutter/material.dart';

/// Tarif per jenis sampah. Harga per kg (minyak jelantah per liter).
/// [kunci] dicocokkan dengan tag lokasi di [Lokasi.tags].
class Tarif {
  final String kunci, nama, ket, unit;
  final int harga;
  final IconData ikon;
  const Tarif(this.kunci, this.nama, this.ket, this.harga, this.unit, this.ikon);
}

const kTarif = <Tarif>[
  Tarif('Plastik', 'Plastik', 'Botol & Cup', 3500, 'kg', Icons.local_drink_outlined),
  Tarif('Kertas', 'Kertas', 'HVS & Koran', 2000, 'kg', Icons.description_outlined),
  Tarif('Kardus', 'Kardus', 'Karton tebal', 2500, 'kg', Icons.inventory_2_outlined),
  Tarif('Logam', 'Logam', 'Besi & Kaleng', 6000, 'kg', Icons.hardware),
  Tarif('Kaca', 'Kaca', 'Botol & pecahan kaca', 1500, 'kg', Icons.wine_bar_outlined),
  Tarif('E-Waste', 'E-Waste', 'Kabel, charger, HP lama', 4000, 'kg', Icons.devices_other),
  Tarif('Minyak', 'Minyak Jelantah', 'Jeriken tertutup', 7000, 'liter', Icons.oil_barrel_outlined),
];

/// Jenis sampah yang diterima sebuah lokasi, diambil dari tag lokasi itu.
List<Tarif> kategoriDiterima(Lokasi l) => [for (final t in kTarif) if (l.tags.any((x) => x.contains(t.kunci))) t];

class Lokasi {
  final String nama, alamat, jam, foto;
  final double km, rating;
  final int ulasan;
  final List<String> tags;
  const Lokasi(this.nama, this.alamat, this.km, this.jam, this.rating, this.ulasan, this.tags, this.foto);
}

const kLokasi = <Lokasi>[
  Lokasi('Bank Sampah Maju Jaya', 'Jl. Tebet Timur Dalam VII No. 14', 1.2, '08:00 - 15:00', 4.8, 128, ['Plastik', 'Kertas', 'Menerima Antar Langsung'], 'assets/images/bank1.jpeg'),
  Lokasi('TPS 3R Berkah Alam', 'Jl. Tebet Raya No. 22', 2.5, '09:00 - 17:00', 4.7, 94, ['E-Waste', 'Besi & Logam', 'Timbangan Digital'], 'assets/images/bank2.jpeg'),
  Lokasi('Drop Point EcoRecycle RW 04', 'Jl. Tebet Barat IV', 3.1, '07:30 - 16:00', 4.9, 62, ['Plastik', 'Kardus', 'Kaca'], 'assets/images/bank3.jpeg'),
  Lokasi('Bank Sampah Sejahtera 08', 'Balai Warga RW 08, Tebet Barat', 1.8, '08:00 - 14:00', 4.9, 84, ['E-Waste', 'Minyak Jelantah'], 'assets/images/bank4.jpeg'),
];

const kKategori = ['Semua', 'Plastik', 'Kertas', 'E-Waste', 'Logam', 'Kaca'];