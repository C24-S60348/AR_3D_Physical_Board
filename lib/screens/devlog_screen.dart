import 'package:flutter/material.dart';

import '../app_version.dart';

/// Developer-only tracker for the "Laporan Penilaian i.-GB (Fasa 1)" findings.
/// Opened by tapping "Pn. Faiizah" on the About screen.
/// Set `done: true` on an item once it is fixed.
class DevLogScreen extends StatelessWidget {
  const DevLogScreen({super.key});

  static const _red = Color(0xFF8B1A1A);

  @override
  Widget build(BuildContext context) {
    final doneCount = _items.where((e) => e.done).length;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _red,
        foregroundColor: Colors.white,
        title: Text('Change log • v$appVersionLabel'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Text(
            'Laporan Penilaian Fasa 1: $doneCount / ${_items.length} selesai',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
          ),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: doneCount / _items.length,
            color: _red,
            backgroundColor: Colors.grey.shade300,
          ),
          const SizedBox(height: 12),
          for (final level in _Severity.values) ...[
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 4),
              child: Text(
                level.label,
                style: TextStyle(fontWeight: FontWeight.w800, color: level.color),
              ),
            ),
            for (final item in _items.where((e) => e.severity == level))
              Card(
                margin: const EdgeInsets.only(bottom: 6),
                child: ListTile(
                  dense: true,
                  leading: Icon(
                    item.done ? Icons.check_circle : Icons.radio_button_unchecked,
                    color: item.done ? Colors.green : level.color,
                  ),
                  title: Text(
                    '${item.id}  ${item.issue}',
                    style: TextStyle(
                      fontSize: 13,
                      decoration: item.done ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  subtitle: Text(item.action, style: const TextStyle(fontSize: 12)),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

enum _Severity {
  high('Tinggi', Color(0xFFC62828)),
  medium('Sederhana', Color(0xFFEF6C00)),
  low('Rendah', Color(0xFF546E7A));

  final String label;
  final Color color;
  const _Severity(this.label, this.color);
}

class _Item {
  final String id;
  final _Severity severity;
  final String issue;
  final String action;
  final bool done;
  const _Item(this.id, this.severity, this.issue, this.action, {this.done = false});
}

const _h = _Severity.high;
const _m = _Severity.medium;
const _l = _Severity.low;

const _items = <_Item>[
  _Item('K01', _h, 'Petak 25 Pintu Gerbang dikenal pasti sebagai Pantai Klebang.', 'Betulkan label atau tambah kandungan Pintu Gerbang.'),
  _Item('K02', _h, 'Aplikasi mengecam tempat di luar viewfinder.', 'Hadkan pengecaman kepada kawasan viewfinder.'),
  _Item('K03', _h, 'Tiada pengecaman 41 saat selepas Bukan, Imbas Semula.', 'Uji semula pada papan fizikal dan betulkan jika berulang.'),
  _Item('K04', _h, 'Tiada arahan pergerakan selepas jawapan.', 'Tambah arahan atau betulkan poster.'),
  _Item('K05', _h, 'Google Play, tutorial dan poster: cara menang berbeza.', 'Tetapkan satu peraturan rasmi.'),
  _Item('K06', _h, 'Imbasan tidak terikat pada giliran; markah boleh ditambah berulang.', 'Hadkan kepada satu imbasan bagi setiap giliran.'),
  _Item('K07', _h, 'Pilihan "Cocunat shake" ditolak (jawapan "Coconut shake").', 'Betulkan ejaan dan semak padanan semua pilihan.'),
  _Item('K08', _h, 'Soalan titik persilangan menerima x = 3, bukan (3, 10).', 'Betulkan kunci jawapan atau ubah soalan kepada cari x.'),
  _Item('K09', _h, 'Nota menulis KD Oumanoff.', 'Tukar kepada Ouessant.'),
  _Item('K10', _h, 'Nota Matematik menulis unit isipadu sebagai m².', 'Tukar kepada m³.'),
  _Item('K11', _h, 'Hukum indeks tertulis aᵐ ⁿ = aᵐⁿ tanpa kurungan lengkap.', 'Tukar kepada (aᵐ)ⁿ = aᵐⁿ.'),
  _Item('K12', _m, 'Google Play menyatakan imbas kad.', 'Tukar kepada imbas papan permainan.'),
  _Item('K13', _m, 'Topik poster tidak sepadan dengan topik aplikasi.', 'Kemaskan poster.'),
  _Item('K14', _m, 'Penamat Tahniah tiada nombor 100.', 'Cetak 100 dan perkataan Tamat pada petak akhir.'),
  _Item('K15', _m, 'Petak 45 dan 88 mengubah kedudukan secara melampau.', 'Semak nilai operasi dan hentikan rantaian.'),
  _Item('K16', _m, 'Pecahan pada bahagian 4 Nota Matematik herot.', 'Hasilkan semula pecahan dengan jelas.'),
  _Item('K17', _m, 'Rumus a⁰ = 1 dan sudut luar tiada syarat penting.', 'Tambah a ≠ 0 dan poligon sekata.'),
  _Item('K18', _m, 'Penerangan median, fungsi dan varians belum lengkap.', 'Lengkapkan mengikut keperluan soalan.'),
  _Item('K19', _m, 'Sampel Pengajian Tinggi lebih sepadan tahap sekolah menengah.', 'Minta pensyarah menyemak dan menaikkan aras soalan.'),
  _Item('K20', _m, 'Format jawapan bertaip tidak dijelaskan; petunjuk input mengelirukan.', 'Terangkan format dan terima bentuk setara.'),
  _Item('K21', _l, 'Bahasa bercampur (Maths for Secondary Students, Dice, Lecturer Admin).', 'Seragamkan kepada Bahasa Malaysia.'),
  _Item('K22', _l, 'Nama i-GB dan i.-GB digunakan serentak.', 'Tetapkan satu nama rasmi.'),
  _Item('K23', _l, 'Label Masjid Cina Melaka bertindih dengan label pada gambar.', 'Buang label dalam gambar atau ubah kedudukan.'),
  _Item('K24', _l, 'Tutorial hanya menunjukkan soalan contoh berformat pilihan.', 'Tunjukkan kedua-dua format jawapan.'),
  _Item('K25', _l, 'Istilah HCF dan LCM dalam nota Bahasa Malaysia.', 'Gunakan FSTB dan GSTK.'),
  _Item('K26', _l, 'Nota Matematik mempunyai tanda rawak dan garis lebihan.', 'Hasilkan semula imej daripada teks asal.'),
];
