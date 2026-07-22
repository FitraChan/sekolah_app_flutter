class TugasModel {
  final int id;
  final String judul;
  final String? deskripsi;
  final String? tanggalBatas;
  final String? namaMapel;

  const TugasModel({
    required this.id,
    required this.judul,
    this.deskripsi,
    this.tanggalBatas,
    this.namaMapel,
  });

  factory TugasModel.fromJson(Map<String, dynamic> json) {
    return TugasModel(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      judul: json['judul_tugas']?.toString() ?? 'Tugas',
      deskripsi:
          json['deskripsi_tugas']?.toString() ?? json['keterangan']?.toString(),
      tanggalBatas: json['tgl_batas_submit']?.toString(),
      namaMapel:
          json['nama_mapel']?.toString() ??
          json['mapel']?['nama_mapel']?.toString(),
    );
  }
}

class QuizModel {
  final int id;
  final String judul;
  final String? deskripsi;
  final String? tanggalMulai;
  final String? tanggalSelesai;

  const QuizModel({
    required this.id,
    required this.judul,
    this.deskripsi,
    this.tanggalMulai,
    this.tanggalSelesai,
  });

  factory QuizModel.fromJson(Map<String, dynamic> json) {
    return QuizModel(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      judul:
          json['judul']?.toString() ?? json['nama_quiz']?.toString() ?? 'Quiz',
      deskripsi:
          json['deskripsi']?.toString() ?? json['keterangan']?.toString(),
      tanggalMulai: json['tanggal_mulai']?.toString(),
      tanggalSelesai:
          json['tanggal_selesai']?.toString() ??
          json['tgl_batas_submit']?.toString(),
    );
  }
}
