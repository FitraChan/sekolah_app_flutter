import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:sekolah_app/core/api.dart';
import 'package:sekolah_app/tugas/detail_tugas_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

class JadwalPage extends StatefulWidget {
  const JadwalPage({super.key});

  @override
  State<JadwalPage> createState() => _JadwalPageState();
}

class _JadwalPageState extends State<JadwalPage> {
  // Ganti dengan URL API Anda.

  bool _isLoading = true;
  String? _errorMessage;

  List<JadwalModel> _jadwal = [];

  @override
  void initState() {
    super.initState();
    _getJadwal();
  }

  Future<void> _getJadwal() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await Network().getData_get('jadwal');

      final dynamic responseData = jsonDecode(response.body);

      debugPrint('Status: ${response.statusCode}');
      debugPrint('Jadwal: $responseData');

      if (responseData is! Map) {
        throw Exception('Format respons server tidak valid.');
      }

      final Map<String, dynamic> json = Map<String, dynamic>.from(responseData);

      if (response.statusCode != 200) {
        throw Exception(
          json['message']?.toString() ?? 'Gagal mengambil jadwal pelajaran.',
        );
      }

      final dynamic data = json['data'];

      if (data is! List) {
        throw Exception('Format data jadwal tidak valid.');
      }

      final List<JadwalModel> hasil = data
          .whereType<Map>()
          .map((item) => JadwalModel.fromJson(Map<String, dynamic>.from(item)))
          .toList();

      // Urutkan berdasarkan urutan hari, kemudian jam mulai.
      hasil.sort((a, b) {
        final int hariCompare = a.urutanHari.compareTo(b.urutanHari);

        if (hariCompare != 0) {
          return hariCompare;
        }

        return a.jamMulai.compareTo(b.jamMulai);
      });

      if (!mounted) return;

      setState(() {
        _jadwal = hasil;
      });
    } on FormatException {
      if (!mounted) return;

      setState(() {
        _errorMessage = 'Respons server bukan JSON yang valid.';
      });
    } catch (e, stackTrace) {
      debugPrint('Error mengambil jadwal: $e');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  static int _urutanHari(String hari) {
    switch (hari.toLowerCase()) {
      case 'senin':
        return 1;
      case 'selasa':
        return 2;
      case 'rabu':
        return 3;
      case 'kamis':
        return 4;
      case 'jumat':
      case "jum'at":
        return 5;
      case 'sabtu':
        return 6;
      case 'minggu':
        return 7;
      default:
        return 8;
    }
  }

  Map<String, List<JadwalModel>> _kelompokJadwal() {
    final Map<String, List<JadwalModel>> hasil = {};

    for (final JadwalModel item in _jadwal) {
      hasil.putIfAbsent(item.namaHari, () => []);
      hasil[item.namaHari]!.add(item);
    }

    return hasil;
  }

  @override
  Widget build(BuildContext context) {
    final Map<String, List<JadwalModel>> jadwalPerHari = _kelompokJadwal();

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FC),
      appBar: AppBar(
        title: const Text(
          'Jadwal Pelajaran',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF103FD3),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: RefreshIndicator(
        onRefresh: _getJadwal,
        child: _buildBody(jadwalPerHari),
      ),
    );
  }

  Widget _buildBody(Map<String, List<JadwalModel>> jadwalPerHari) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 100),
          Icon(
            Icons.error_outline_rounded,
            size: 72,
            color: Colors.red.shade400,
          ),
          const SizedBox(height: 16),
          Text(
            _errorMessage!,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, color: Color(0xFF475569)),
          ),
          const SizedBox(height: 20),
          Center(
            child: ElevatedButton.icon(
              onPressed: _getJadwal,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Coba Lagi'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF103FD3),
                foregroundColor: Colors.white,
              ),
            ),
          ),
        ],
      );
    }

    if (_jadwal.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: const [
          SizedBox(height: 100),
          Icon(
            Icons.calendar_month_outlined,
            size: 80,
            color: Color(0xFF94A3B8),
          ),
          SizedBox(height: 16),
          Text(
            'Jadwal pelajaran belum tersedia.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: Color(0xFF475569),
            ),
          ),
        ],
      );
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        _buildHeader(),
        const SizedBox(height: 20),
        ...jadwalPerHari.entries.map((entry) {
          return _buildHariSection(namaHari: entry.key, items: entry.value);
        }),
      ],
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF103FD3), Color(0xFF3B82F6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF103FD3).withOpacity(0.20),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.18),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.calendar_month_rounded,
              color: Colors.white,
              size: 32,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Jadwal Pelajaran',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '${_jadwal.length} jadwal tersedia',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.85),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHariSection({
    required String namaHari,
    required List<JadwalModel> items,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 5,
                height: 24,
                decoration: BoxDecoration(
                  color: const Color(0xFF103FD3),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                namaHari,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E293B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...items.map(_buildJadwalCard),
        ],
      ),
    );
  }

  Widget _buildJadwalCard(JadwalModel item) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          // Aksi ketika diklik
          final int? idTransAjar = item.idTransAjar;

          if (idTransAjar == null || idTransAjar <= 0) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Data tugas belum tersedia.'),
                backgroundColor: Color(0xFFF59E0B),
              ),
            );

            return;
          }

          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => DetailTugasPage(transAjarId: idTransAjar),
            ),
          );
        },
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 72,
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.schedule_rounded,
                      color: Color(0xFF103FD3),
                      size: 22,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.jamMulai,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF103FD3),
                        fontSize: 13,
                      ),
                    ),
                    const Text(
                      's.d.',
                      style: TextStyle(color: Color(0xFF64748B), fontSize: 11),
                    ),
                    Text(
                      item.jamSelesai,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF103FD3),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.namaMapel,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _buildInfo(
                      icon: Icons.person_outline_rounded,
                      text: item.namaGuru,
                    ),
                    const SizedBox(height: 7),
                    _buildInfo(
                      icon: Icons.meeting_room_outlined,
                      text: item.namaKelas,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfo({required IconData icon, required String text}) {
    return Row(
      children: [
        Icon(icon, size: 18, color: const Color(0xFF64748B)),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 14, color: Color(0xFF64748B)),
          ),
        ),
      ],
    );
  }
}

class JadwalModel {
  final int id;
  final int idJadwal;
  final int idHari;
  final int idJam;
  final int urutanHari;
  final int idMapel;
  final int idGtk;
  final int idKelas;
  final int idTransAjar;

  final String namaMapel;
  final String namaGuru;
  final String namaKelas;
  final String namaHari;
  final String jamMulai;
  final String jamSelesai;

  const JadwalModel({
    required this.id,
    required this.idJadwal,
    required this.idHari,
    required this.idJam,
    required this.urutanHari,
    required this.idMapel,
    required this.idGtk,
    required this.idKelas,
    required this.namaMapel,
    required this.namaGuru,
    required this.namaKelas,
    required this.namaHari,
    required this.jamMulai,
    required this.jamSelesai,
    required this.idTransAjar,
  });

  factory JadwalModel.fromJson(Map<String, dynamic> json) {
    return JadwalModel(
      id: _parseInt(json['id_penjadwalan_hari']),
      idJadwal: _parseInt(json['id_jadwal'] ?? json['idpenjadwalan']),
      idHari: _parseInt(json['id_hari']),
      idJam: _parseInt(json['id_jam']),
      urutanHari: _parseInt(json['urutan_hari']),
      idMapel: _parseInt(json['id_mapel']),
      idGtk: _parseInt(json['id_gtk']),
      idKelas: _parseInt(json['id_kelas']),
      idTransAjar: _parseInt(json['id_trans_ajar']),

      namaMapel: json['nama_mapel']?.toString().trim().isNotEmpty == true
          ? json['nama_mapel'].toString().trim()
          : 'Mata pelajaran',

      namaGuru: json['nama_gtk']?.toString().trim().isNotEmpty == true
          ? json['nama_gtk'].toString().trim()
          : 'Guru belum ditentukan',

      namaKelas: json['nama_kelas']?.toString().trim().isNotEmpty == true
          ? json['nama_kelas'].toString().trim()
          : 'Kelas belum ditentukan',

      namaHari: json['nama_hari']?.toString().trim().isNotEmpty == true
          ? json['nama_hari'].toString().trim()
          : 'Hari belum ditentukan',

      jamMulai: _formatJam(json['jam_awal']),
      jamSelesai: _formatJam(json['jam_akhir']),
    );
  }

  static int _parseInt(dynamic value) {
    if (value is int) {
      return value;
    }

    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static String _formatJam(dynamic value) {
    final String jam = value?.toString().trim() ?? '';

    if (jam.isEmpty) {
      return '--:--';
    }

    // 08:00:00 menjadi 08:00.
    if (jam.length >= 5) {
      return jam.substring(0, 5);
    }

    return jam;
  }
}
