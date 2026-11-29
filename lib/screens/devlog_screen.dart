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
                  subtitle: Text(
                    [
                      if (item.tag.isNotEmpty) '[${item.tag}]',
                      item.action,
                      if (item.note.isNotEmpty) '\n${item.note}',
                    ].join(' '),
                    style: const TextStyle(fontSize: 12),
                  ),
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
  final String tag;
  final String note;
  const _Item(this.id, this.severity, this.issue, this.action,
      {this.done = false, this.tag = '', this.note = ''});
}

const _h = _Severity.high;
const _m = _Severity.medium;
const _l = _Severity.low;

const _items = <_Item>[
  _Item('K01', _h, 'Petak 25 Pintu Gerbang dikenal pasti sebagai Pantai Klebang.', 'Betulkan label atau tambah kandungan Pintu Gerbang.', done: true, tag: 'PAPAN PERLU CETAK SEMULA', note: 'Imej imbasan baharu pantaiklebang-new-v2 dibuat; imej lama dikekalkan supaya papan cetakan lama masih boleh diimbas. Kad bertulis PANTAI KLEBANG perlu dicetak semula sebagai PINTU GERBANG.'),
  _Item('K02', _h, 'Aplikasi mengecam tempat di luar viewfinder.', 'Hadkan pengecaman kepada kawasan viewfinder.', done: true, tag: 'SIAP', note: 'Android dan iOS hanya melaporkan imej yang pusatnya dalam kotak viewfinder dan kad perlu kekal sesaat.'),
  _Item('K03', _h, 'Tiada pengecaman 41 saat selepas Bukan, Imbas Semula.', 'Uji semula pada papan fizikal dan betulkan jika berulang.', done: true, tag: 'SIAP - UJI PAPAN', note: 'Selepas 8 saat tanpa imbasan, tip dan butang Pilih petak secara manual dipaparkan. Imej yang ditolak diabaikan. Uji semula pada papan fizikal.'),
  _Item('K04', _h, 'Tiada arahan pergerakan selepas jawapan.', 'Tambah arahan atau betulkan poster.', done: true, tag: 'SIAP', note: 'Selepas jawapan, kad Giliran Seterusnya menerangkan cara dadu, gerak dan imbas.'),
  _Item('K05', _h, 'Google Play, tutorial dan poster: cara menang berbeza.', 'Tetapkan satu peraturan rasmi.', done: false, tag: 'PERLU KEPUTUSAN', note: 'Cadangan: mula petak 1, baling dadu, petak gambar = imbas dan jawab, petak Matematik = kira dan gerak, sampai 100 dahulu menang, masa sama = markah tertinggi. Putuskan: perlu nombor tepat ke 100? jawapan salah ada kesan gerakan? petak Matematik ke petak gambar perlu jawab?'),
  _Item('K06', _h, 'Imbasan tidak terikat pada giliran; markah boleh ditambah berulang.', 'Hadkan kepada satu imbasan bagi setiap giliran.', done: true, tag: 'SIAP', note: 'Skrin Giliran Seterusnya mengunci pengimbas sehingga pemain sahkan sudah bergerak; petak sama tidak boleh dijawab dua kali berturut-turut.'),
  _Item('K07', _h, 'Pilihan "Cocunat shake" ditolak (jawapan "Coconut shake").', 'Betulkan ejaan dan semak padanan semua pilihan.', done: true, tag: 'SIAP (SERVER)', note: 'Tiada soalan Cocunat; soalan 167 betul.'),
  _Item('K08', _h, 'Soalan titik persilangan menerima x = 3, bukan (3, 10).', 'Betulkan kunci jawapan atau ubah soalan kepada cari x.', done: true, tag: 'SIAP (SERVER)', note: 'Soalan 74 menerima (3, 10), 3, 10 dan x = 3, y = 10.'),
  _Item('K09', _h, 'Nota menulis KD Oumanoff.', 'Tukar kepada Ouessant.', done: true, tag: 'SIAP (SERVER)', note: 'Nota 10 sudah menulis Ouessant.'),
  _Item('K10', _h, 'Nota Matematik menulis unit isipadu sebagai m².', 'Tukar kepada m³.', done: false, tag: 'PERLU IMEJ NOTA', note: 'Ralat berada dalam imej nota 12; perlu hasilkan semula imej dan muat naik melalui admin.'),
  _Item('K11', _h, 'Hukum indeks tertulis aᵐ ⁿ = aᵐⁿ tanpa kurungan lengkap.', 'Tukar kepada (aᵐ)ⁿ = aᵐⁿ.', done: false, tag: 'PERLU IMEJ NOTA', note: 'Imej nota 12 perlu menunjukkan (aᵐ)ⁿ = aᵐⁿ dengan jelas.'),
  _Item('K12', _m, 'Google Play menyatakan imbas kad.', 'Tukar kepada imbas papan permainan.', done: false, tag: 'PERLU KEMAS KINI PLAY', note: 'Tukar teks Google Play: imbas papan permainan (bukan kad). Lihat cadangan penerangan baharu.'),
  _Item('K13', _m, 'Topik poster tidak sepadan dengan topik aplikasi.', 'Kemaskan poster.', done: false, tag: 'PERLU POSTER', note: 'Topik poster (Sejarah, Tempat Bersejarah, Budaya) mesti ditukar kepada 4 topik aplikasi: Matematik Sekolah Rendah, Menengah, Pengajian Tinggi dan Pelancongan Melaka.'),
  _Item('K14', _m, 'Penamat Tahniah tiada nombor 100.', 'Cetak 100 dan perkataan Tamat pada petak akhir.', done: false, tag: 'PERLU POSTER / PAPAN', note: 'Petak akhir papan perlu dicetak 100 dan TAMAT; skrin Tahniah dalam aplikasi juga perlu sebut petak 100.'),
  _Item('K15', _m, 'Petak 45 dan 88 mengubah kedudukan secara melampau.', 'Semak nilai operasi dan hentikan rantaian.'),
  _Item('K16', _m, 'Pecahan pada bahagian 4 Nota Matematik herot.', 'Hasilkan semula pecahan dengan jelas.'),
  _Item('K17', _m, 'Rumus a⁰ = 1 dan sudut luar tiada syarat penting.', 'Tambah a ≠ 0 dan poligon sekata.'),
  _Item('K18', _m, 'Penerangan median, fungsi dan varians belum lengkap.', 'Lengkapkan mengikut keperluan soalan.'),
  _Item('K19', _m, 'Sampel Pengajian Tinggi lebih sepadan tahap sekolah menengah.', 'Minta pensyarah menyemak dan menaikkan aras soalan.'),
  _Item('K20', _m, 'Format jawapan bertaip tidak dijelaskan; petunjuk input mengelirukan.', 'Terangkan format dan terima bentuk setara.'),
  _Item('K21', _l, 'Bahasa bercampur (Maths for Secondary Students, Dice, Lecturer Admin).', 'Seragamkan kepada Bahasa Malaysia.', done: false, tag: 'DITANGGUH', note: 'Tidak dibuat sekarang; ingat untuk fasa seterusnya.'),
  _Item('K22', _l, 'Nama i-GB dan i.-GB digunakan serentak.', 'Tetapkan satu nama rasmi.', done: true, tag: 'SIAP', note: 'Semua teks paparan aplikasi guna i.-GB. Poster masih tulis i-GB.'),
  _Item('K23', _l, 'Label Masjid Cina Melaka bertindih dengan label pada gambar.', 'Buang label dalam gambar atau ubah kedudukan.', done: false, tag: 'PERLU POSTER', note: 'Poster perlu dikemas kini: label Masjid Cina Melaka bertindih dengan label dalam gambar.'),
  _Item('K24', _l, 'Tutorial hanya menunjukkan soalan contoh berformat pilihan.', 'Tunjukkan kedua-dua format jawapan.'),
  _Item('K25', _l, 'Istilah HCF dan LCM dalam nota Bahasa Malaysia.', 'Gunakan FSTB dan GSTK.', done: false, tag: 'PERLU IMEJ NOTA', note: 'HCF = FSTB (Faktor Sepunya Terbesar), LCM = GSTK (Gandaan Sepunya Terkecil). Istilah Bahasa Malaysia untuk perkara yang sama; ganti dalam imej nota 12.'),
  _Item('K26', _l, 'Nota Matematik mempunyai tanda rawak dan garis lebihan.', 'Hasilkan semula imej daripada teks asal.', done: false, tag: 'PERLU IMEJ NOTA / TUTORIAL', note: 'Imej nota dan imej tutorial perlu dikemas kini.'),
];
