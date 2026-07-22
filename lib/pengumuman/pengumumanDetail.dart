import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:intl/intl.dart';
import 'package:sekolah_app/pengumuman/pengumumanModel.dart';

class DetailPengumumanPage extends StatelessWidget {
  final Pengumuman pengumuman;

  const DetailPengumumanPage({super.key, required this.pengumuman});

  String formatTanggal(DateTime? tanggal) {
    if (tanggal == null) {
      return '-';
    }

    return DateFormat('dd MMMM yyyy', 'id_ID').format(tanggal.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    final DateTime? tanggal = pengumuman.publishAt ?? pengumuman.createdAt;

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Pengumuman')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              pengumuman.judul,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            Text(
              formatTanggal(tanggal),
              style: const TextStyle(color: Colors.grey),
            ),

            const SizedBox(height: 16),

            Html(data: pengumuman.isi),

            const SizedBox(height: 16),

            if (pengumuman.targets.isNotEmpty)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: pengumuman.targets.map((target) {
                  return Chip(
                    label: Text(
                      target.targetId == null
                          ? target.targetType
                          : '${target.targetType} #${target.targetId}',
                    ),
                  );
                }).toList(),
              ),
          ],
        ),
      ),
    );
  }
}
