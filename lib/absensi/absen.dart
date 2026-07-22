import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:sekolah_app/core/api.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Absen extends StatefulWidget {
  const Absen({super.key});

  @override
  State<Absen> createState() => _AbsensiPageState();
}

class _AbsensiPageState extends State<Absen> {
  bool isLoading = true;
  String? errorMessage;
  List<dynamic> dataAbsensi = [];

  final String baseUrl = 'absensi';

  @override
  void initState() {
    super.initState();
    getAbsensi();
  }

  Future<void> getAbsensi() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final response = await Network().getData_get(baseUrl);

      final body = json.decode(response.body);
      if (response.statusCode == 200 && body['success'] == true) {
        setState(() {
          dataAbsensi = body['data'];
        });
      } else {
        setState(() {
          errorMessage = body['message'] ?? 'Gagal mengambil data absensi';
        });
      }
    } on SocketException {
      setState(() {
        errorMessage = 'Tidak ada koneksi internet';
      });
    } on FormatException {
      setState(() {
        errorMessage = 'Response server tidak valid';
      });
    } catch (e) {
      setState(() {
        errorMessage = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  Color statusColor(String value) {
    final status = value.toString().toUpperCase();

    if (status == 'H' || status == 'HADIR') {
      return const Color(0xFF10B981);
    } else if (status == 'I' || status == 'IZIN') {
      return const Color(0xFFF59E0B);
    } else if (status == 'S' || status == 'SAKIT') {
      return const Color(0xFF3B82F6);
    } else if (status == 'A' || status == 'ALPHA') {
      return const Color(0xFFEF4444);
    }

    return const Color(0xFF9CA3AF);
  }

  Widget statusBadge(String value) {
    final text = value.toString();
    final color = statusColor(text);

    return Container(
      width: 38,
      height: 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withOpacity(0.14),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 13,
        ),
      ),
    );
  }

  DataColumn tableColumn(String title) {
    return DataColumn(
      label: Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          color: Color(0xFF111827),
        ),
      ),
    );
  }

  DataCell tableCell(String value) {
    return DataCell(statusBadge(value));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        title: const Text('Absensi Siswa'),
        backgroundColor: const Color(0xFF2563EB),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: getAbsensi,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: buildBody(),
    );
  }

  Widget buildBody() {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 72,
                color: Colors.red,
              ),
              const SizedBox(height: 16),
              Text(
                errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 15, color: Color(0xFF374151)),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: getAbsensi,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Coba Lagi'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2563EB),
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (dataAbsensi.isEmpty) {
      return const Center(
        child: Text(
          'Data absensi belum tersedia',
          style: TextStyle(color: Color(0xFF6B7280), fontSize: 16),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: getAbsensi,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [buildHeader(), const SizedBox(height: 18), buildTable()],
      ),
    );
  }

  Widget buildHeader() {
    final siswa = dataAbsensi.first;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2563EB), Color(0xFF60A5FA)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2563EB).withOpacity(0.25),
            blurRadius: 18,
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
              size: 34,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  siswa['nama_siswa']?.toString() ?? '-',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'NIPD: ${siswa['nipd'] ?? '-'}',
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                ),
                const SizedBox(height: 4),
                Text(
                  '${dataAbsensi.length} mata pelajaran',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget buildTable() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowColor: WidgetStateProperty.all(const Color(0xFFEFF6FF)),
            dataRowMinHeight: 58,
            dataRowMaxHeight: 68,
            columnSpacing: 18,
            horizontalMargin: 16,
            columns: [
              tableColumn('Mapel'),
              tableColumn('P1'),
              tableColumn('P2'),
              tableColumn('P3'),
              tableColumn('P4'),
              tableColumn('P5'),
              tableColumn('P6'),
              tableColumn('P7'),
              tableColumn('P8'),
              tableColumn('P9'),
              tableColumn('P10'),
              tableColumn('P11'),
              tableColumn('P12'),
              tableColumn('P13'),
              tableColumn('P14'),
              tableColumn('P15'),
              tableColumn('P16'),
            ],
            rows: dataAbsensi.map((item) {
              final pertemuan = item['pertemuan'] ?? {};

              return DataRow(
                cells: [
                  DataCell(
                    SizedBox(
                      width: 160,
                      child: Text(
                        item['mapel']?.toString() ?? '-',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF111827),
                        ),
                      ),
                    ),
                  ),
                  tableCell(pertemuan['p1']?.toString() ?? '-'),
                  tableCell(pertemuan['p2']?.toString() ?? '-'),
                  tableCell(pertemuan['p3']?.toString() ?? '-'),
                  tableCell(pertemuan['p4']?.toString() ?? '-'),
                  tableCell(pertemuan['p5']?.toString() ?? '-'),
                  tableCell(pertemuan['p6']?.toString() ?? '-'),
                  tableCell(pertemuan['p7']?.toString() ?? '-'),
                  tableCell(pertemuan['p8']?.toString() ?? '-'),
                  tableCell(pertemuan['p9']?.toString() ?? '-'),
                  tableCell(pertemuan['p10']?.toString() ?? '-'),
                  tableCell(pertemuan['p11']?.toString() ?? '-'),
                  tableCell(pertemuan['p12']?.toString() ?? '-'),
                  tableCell(pertemuan['p13']?.toString() ?? '-'),
                  tableCell(pertemuan['p14']?.toString() ?? '-'),
                  tableCell(pertemuan['p15']?.toString() ?? '-'),
                  tableCell(pertemuan['p16']?.toString() ?? '-'),
                ],
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}
