import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_version.dart';

/// Set to `true` once the text has been pasted into each store (K05, K12).
const _playStoreUpdated = true;
const _appStoreUpdated = false;

const _storeListingText = '''i.-GB (Interactive Game Board) adalah aplikasi permainan papan interaktif yang menggabungkan teknologi Augmented Reality (AR) dengan pembelajaran Matematik dan Pelancongan Melaka.

🏛️ TENTANG PERMAINAN
Direka untuk dimainkan bersama papan fizikal i.-GB, aplikasi ini menghidupkan pengalaman bermain dengan paparan AR yang menakjubkan. Setiap balingan dadu membawa pemain ke satu petualangan ilmu yang menyeronokkan!

📚 TOPIK PEMBELAJARAN
Pilih daripada 4 topik menarik:
• Matematik Sekolah Rendah — Soalan Matematik untuk pelajar sekolah rendah
• Matematik Sekolah Menengah — Soalan Matematik untuk pelajar sekolah menengah
• Matematik Pengajian Tinggi — Cabaran Matematik peringkat universiti
• Pelancongan Melaka — Ketahui destinasi dan tarikan pelancongan Melaka

🎮 CARA BERMAIN
1. Masukkan nama pemain
2. Pilih topik pembelajaran
3. Mulakan di petak 1 dan baling dadu
4. Petak tempat/bangunan: imbas papan permainan menggunakan kamera, kemudian jawab soalan yang muncul melalui AR
5. Petak Matematik: hanya gerak mengikut operasi (contoh +12 = maju 12 petak), tiada soalan
6. Jawapan betul: kekal di petak itu dan dapat markah. Jawapan salah: undur ke petak sebelum ini
7. Pemain pertama sampai tepat di petak 100 menang (perlu nombor dadu yang tepat)!

✨ CIRI-CIRI UTAMA
• Teknologi Augmented Reality (AR) yang interaktif
• 4 topik pembelajaran merangkumi pelbagai peringkat
• Soalan pelbagai aras untuk semua peringkat pengajian
• Rekabentuk menarik bertema warisan Melaka
• Sesuai untuk pelajar, guru, dan keluarga

📍 Sesuai untuk aktiviti pembelajaran di sekolah, rumah, atau program pendidikan.

Dibangunkan oleh AF1 Productions.''';

class _StoreListingCard extends StatelessWidget {
  const _StoreListingCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Teks Google Play / App Store (K05, K12)',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
            ),
            const SizedBox(height: 6),
            _statusRow('Google Play', _playStoreUpdated),
            _statusRow('App Store', _appStoreUpdated),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              constraints: const BoxConstraints(maxHeight: 220),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(6),
              ),
              child: const SingleChildScrollView(
                child: SelectableText(
                  _storeListingText,
                  style: TextStyle(fontSize: 12),
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                icon: const Icon(Icons.copy, size: 18),
                label: const Text('Salin teks'),
                onPressed: () {
                  Clipboard.setData(const ClipboardData(text: _storeListingText));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Teks disalin')),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusRow(String label, bool done) => Row(
        children: [
          Icon(
            done ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 18,
            color: done ? Colors.green : Colors.orange,
          ),
          const SizedBox(width: 6),
          Text('$label: ${done ? 'sudah dikemas kini' : 'belum dikemas kini'}',
              style: const TextStyle(fontSize: 12)),
        ],
      );
}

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
          const _StoreListingCard(),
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
  _Item('K05', _h, 'Google Play, tutorial dan poster: cara menang berbeza.', 'Tetapkan satu peraturan rasmi.', done: true, tag: 'SIAP - KEMAS KINI PLAY/STORE', note: 'Peraturan diputuskan: mula petak 1, baling dadu; petak tempat/bangunan = imbas dan jawab (betul = kekal, salah = undur ke petak sebelum ini); petak Matematik = gerak ikut operasi (cth +12), tiada soalan; perlu tepat di petak 100 untuk menang. Tutorial aplikasi sudah dikemas kini; salin teks ke Google Play/App Store. Poster ditangguh.'),
  _Item('K06', _h, 'Imbasan tidak terikat pada giliran; markah boleh ditambah berulang.', 'Hadkan kepada satu imbasan bagi setiap giliran.', done: true, tag: 'SIAP', note: 'Skrin Giliran Seterusnya mengunci pengimbas sehingga pemain sahkan sudah bergerak; petak sama tidak boleh dijawab dua kali berturut-turut.'),
  _Item('K07', _h, 'Pilihan "Cocunat shake" ditolak (jawapan "Coconut shake").', 'Betulkan ejaan dan semak padanan semua pilihan.', done: true, tag: 'SIAP (SERVER)', note: 'Tiada soalan Cocunat; soalan 167 betul.'),
  _Item('K08', _h, 'Soalan titik persilangan menerima x = 3, bukan (3, 10).', 'Betulkan kunci jawapan atau ubah soalan kepada cari x.', done: true, tag: 'SIAP (SERVER)', note: 'Soalan 74 menerima (3, 10), 3, 10 dan x = 3, y = 10.'),
  _Item('K09', _h, 'Nota menulis KD Oumanoff.', 'Tukar kepada Ouessant.', done: true, tag: 'SIAP (SERVER)', note: 'Nota 10 sudah menulis Ouessant.'),
  _Item('K10', _h, 'Nota Matematik menulis unit isipadu sebagai m².', 'Tukar kepada m³.', done: true, tag: 'SIAP (IMEJ NOTA)', note: 'Ralat berada dalam imej nota 12; perlu hasilkan semula imej dan muat naik melalui admin.'),
  _Item('K11', _h, 'Hukum indeks tertulis aᵐ ⁿ = aᵐⁿ tanpa kurungan lengkap.', 'Tukar kepada (aᵐ)ⁿ = aᵐⁿ.', done: true, tag: 'SIAP (IMEJ NOTA)', note: 'Imej nota 12 perlu menunjukkan (aᵐ)ⁿ = aᵐⁿ dengan jelas.'),
  _Item('K12', _m, 'Google Play menyatakan imbas kad.', 'Tukar kepada imbas papan permainan.', done: false, tag: 'PERLU KEMAS KINI PLAY', note: 'Teks baharu (imbas papan permainan) sudah ada di bahagian atas skrin ini; salin ke Google Play dan App Store.'),
  _Item('K13', _m, 'Topik poster tidak sepadan dengan topik aplikasi.', 'Kemaskan poster.', done: false, tag: 'PERLU POSTER', note: 'Topik poster (Sejarah, Tempat Bersejarah, Budaya) mesti ditukar kepada 4 topik aplikasi: Matematik Sekolah Rendah, Menengah, Pengajian Tinggi dan Pelancongan Melaka.'),
  _Item('K14', _m, 'Penamat Tahniah tiada nombor 100.', 'Cetak 100 dan perkataan Tamat pada petak akhir.', done: false, tag: 'PERLU POSTER / PAPAN', note: 'Petak akhir papan perlu dicetak 100 dan TAMAT; skrin Tahniah dalam aplikasi juga perlu sebut petak 100.'),
  _Item('K15', _m, 'Petak 45 dan 88 mengubah kedudukan secara melampau.', 'Semak nilai operasi dan hentikan rantaian.'),
  _Item('K16', _m, 'Pecahan pada bahagian 4 Nota Matematik herot.', 'Hasilkan semula pecahan dengan jelas.', done: true, tag: 'SIAP (IMEJ NOTA)'),
  _Item('K17', _m, 'Rumus a⁰ = 1 dan sudut luar tiada syarat penting.', 'Tambah a ≠ 0 dan poligon sekata.', done: true, tag: 'SIAP (IMEJ NOTA)'),
  _Item('K18', _m, 'Penerangan median, fungsi dan varians belum lengkap.', 'Lengkapkan mengikut keperluan soalan.', done: true, tag: 'SIAP (IMEJ NOTA)'),
  _Item('K19', _m, 'Sampel Pengajian Tinggi lebih sepadan tahap sekolah menengah.', 'Minta pensyarah menyemak dan menaikkan aras soalan.'),
  _Item('K20', _m, 'Format jawapan bertaip tidak dijelaskan; petunjuk input mengelirukan.', 'Terangkan format dan terima bentuk setara.', done: true, tag: 'SIAP', note: 'Petunjuk input kini: Contoh 12, 1/2, y = 3x + 2; teks bantuan: pecahan 1/2 atau 0.5, kuasa x^3 atau x³, ruang diabaikan. Padanan sedia ada menerima 0.5 = 1/2, x^3 = x³ dan abaikan ruang/huruf besar. Uji y = 3x + 2 dan 1/x³ pada peranti.'),
  _Item('K21', _l, 'Bahasa bercampur (Maths for Secondary Students, Dice, Lecturer Admin).', 'Seragamkan kepada Bahasa Malaysia.', done: false, tag: 'DITANGGUH', note: 'Tidak dibuat sekarang; ingat untuk fasa seterusnya.'),
  _Item('K22', _l, 'Nama i-GB dan i.-GB digunakan serentak.', 'Tetapkan satu nama rasmi.', done: true, tag: 'SIAP', note: 'Semua teks paparan aplikasi guna i.-GB. Poster masih tulis i-GB.'),
  _Item('K23', _l, 'Label Masjid Cina Melaka bertindih dengan label pada gambar.', 'Buang label dalam gambar atau ubah kedudukan.', done: false, tag: 'PERLU POSTER', note: 'Poster perlu dikemas kini: label Masjid Cina Melaka bertindih dengan label dalam gambar.'),
  _Item('K24', _l, 'Tutorial hanya menunjukkan soalan contoh berformat pilihan.', 'Tunjukkan kedua-dua format jawapan.'),
  _Item('K25', _l, 'Istilah HCF dan LCM dalam nota Bahasa Malaysia.', 'Gunakan FSTB dan GSTK.', done: true, tag: 'SIAP (IMEJ NOTA)', note: 'HCF = FSTB (Faktor Sepunya Terbesar), LCM = GSTK (Gandaan Sepunya Terkecil). Istilah Bahasa Malaysia untuk perkara yang sama; ganti dalam imej nota 12.'),
  _Item('K26', _l, 'Nota Matematik mempunyai tanda rawak dan garis lebihan.', 'Hasilkan semula imej daripada teks asal.', done: true, tag: 'SIAP (IMEJ NOTA)', note: 'Imej nota sudah dikemas kini. Skrin tutorial aplikasi tidak guna imej.'),
];
