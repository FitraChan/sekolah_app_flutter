class Pengumuman {
  final int id;
  final String judul;
  final String isi;
  final String prioritas;
  final bool isPinned;
  final DateTime? publishAt;
  final DateTime? createdAt;
  final List<TargetPengumuman> targets;

  Pengumuman({
    required this.id,
    required this.judul,
    required this.isi,
    required this.prioritas,
    required this.isPinned,
    this.publishAt,
    this.createdAt,
    required this.targets,
  });

  factory Pengumuman.fromJson(Map<String, dynamic> json) {
    return Pengumuman(
      id: int.tryParse(json['id'].toString()) ?? 0,
      judul: json['judul']?.toString() ?? '-',
      isi: json['isi']?.toString() ?? '',
      prioritas: json['prioritas']?.toString() ?? 'normal',
      isPinned:
          json['is_pinned'] == true ||
          json['is_pinned'] == 1 ||
          json['is_pinned'].toString() == '1',
      publishAt: json['publish_at'] != null
          ? DateTime.tryParse(json['publish_at'].toString())
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      targets: (json['targets'] as List<dynamic>? ?? [])
          .map(
            (item) =>
                TargetPengumuman.fromJson(Map<String, dynamic>.from(item)),
          )
          .toList(),
    );
  }
}

class TargetPengumuman {
  final int id;
  final String targetType;
  final int? targetId;

  TargetPengumuman({required this.id, required this.targetType, this.targetId});

  factory TargetPengumuman.fromJson(Map<String, dynamic> json) {
    return TargetPengumuman(
      id: int.tryParse(json['id'].toString()) ?? 0,
      targetType: json['target_type']?.toString() ?? '',
      targetId: json['target_id'] != null
          ? int.tryParse(json['target_id'].toString())
          : null,
    );
  }
}
