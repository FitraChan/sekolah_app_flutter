import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:sekolah_app/core/api.dart';
import 'package:sekolah_app/tugas/tugas_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TugasResponse {
  final List<TugasModel> tugas;
  final List<QuizModel> quiz;

  const TugasResponse({required this.tugas, required this.quiz});
}

class TugasService {
  // Untuk emulator Android gunakan 10.0.2.2.
  // Untuk HP fisik gunakan IP komputer, misalnya 192.168.1.10.
  static const String baseUrl = 'tugas';

  static Future<TugasResponse> getTugas() async {
    final response = await Network().getData_get(baseUrl);

    Map<String, dynamic> responseData;

    try {
      final dynamic decoded = jsonDecode(response.body);

      if (decoded is! Map<String, dynamic>) {
        throw const FormatException();
      }

      responseData = decoded;
      print(responseData['tugas']);
    } catch (_) {
      throw Exception(
        // print();
        'Respons server tidak valid. Status: ${response.statusCode}',
      );
    }

    if (response.statusCode == 401) {
      throw Exception('Sesi login telah berakhir.');
    }

    if (response.statusCode != 200) {
      throw Exception(
        responseData['message']?.toString() ?? 'Gagal mengambil data tugas.',
      );
    }

    final List<TugasModel> daftarTugas = [];

    print(responseData['tugas']);

    final List<dynamic> jadwalData = responseData['tugas'] is List
        ? responseData['tugas'] as List<dynamic>
        : [];

    for (final dynamic jadwalItem in jadwalData) {
      if (jadwalItem is! Map<String, dynamic>) {
        continue;
      }

      final dynamic mapelData = jadwalItem['mapel'];

      final String namaMapel = mapelData is Map<String, dynamic>
          ? mapelData['nama_mapel']?.toString() ??
                mapelData['nama']?.toString() ??
                'Mata pelajaran'
          : 'Mata pelajaran';

      final dynamic transAjarData =
          jadwalItem['trans_ajar'] ?? jadwalItem['transAjar'];

      if (transAjarData is! List) {
        continue;
      }

      for (final dynamic tugasItem in transAjarData) {
        if (tugasItem is! Map<String, dynamic>) {
          continue;
        }

        daftarTugas.add(TugasModel.fromJson(tugasItem, namaMapel: namaMapel));
      }
    }

    final List<dynamic> quizData = responseData['quiz'] is List
        ? responseData['quiz'] as List<dynamic>
        : [];

    final List<QuizModel> daftarQuiz = quizData
        .whereType<Map<String, dynamic>>()
        .map(QuizModel.fromJson)
        .toList();

    return TugasResponse(tugas: daftarTugas, quiz: daftarQuiz);
  }
}
