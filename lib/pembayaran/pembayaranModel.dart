class PembayaranResponse {
  final SiswaPembayaran siswa;
  final List<ItemPembayaran> pembayaran;

  const PembayaranResponse({required this.siswa, required this.pembayaran});

  factory PembayaranResponse.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>? ?? {};

    return PembayaranResponse(
      siswa: SiswaPembayaran.fromJson(
        data['siswa'] as Map<String, dynamic>? ?? {},
      ),
      pembayaran: (data['pembayaran'] as List<dynamic>? ?? [])
          .map((item) => ItemPembayaran.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }
}

class SiswaPembayaran {
  final String nipd;
  final String namaLengkap;
  final String kelas;
  final String jurusan;
  final String thnAjaran;

  const SiswaPembayaran({
    required this.nipd,
    required this.namaLengkap,
    required this.kelas,
    required this.jurusan,
    required this.thnAjaran,
  });

  factory SiswaPembayaran.fromJson(Map<String, dynamic> json) {
    return SiswaPembayaran(
      nipd: json['nipd']?.toString() ?? '-',
      namaLengkap: json['nama_lengkap']?.toString() ?? '-',
      kelas: json['kelas']?.toString() ?? '-',
      jurusan: json['jurusan']?.toString() ?? '-',
      thnAjaran: json['thn_ajaran']?.toString() ?? '-',
    );
  }
}

class ItemPembayaran {
  final int idItem;
  final String namaItem;
  final double kewajiban;
  final double potongan;
  final double dibayar;
  final double sisa;

  const ItemPembayaran({
    required this.idItem,
    required this.namaItem,
    required this.kewajiban,
    required this.potongan,
    required this.dibayar,
    required this.sisa,
  });

  factory ItemPembayaran.fromJson(Map<String, dynamic> json) {
    return ItemPembayaran(
      idItem: int.tryParse(json['id_item']?.toString() ?? '0') ?? 0,
      namaItem: json['nama_item']?.toString() ?? '-',
      kewajiban: _toDouble(json['kewajiban']),
      potongan: _toDouble(json['potongan']),
      dibayar: _toDouble(json['dibayar']),
      sisa: _toDouble(json['sisa']),
    );
  }

  static double _toDouble(dynamic value) {
    if (value == null) return 0;

    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(value.toString()) ?? 0;
  }
}
