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

    Map<String, dynamic> responseData = {};

    try {
      responseData = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      throw Exception('Respons server tidak valid.');
    }

    if (response.statusCode == 401) {
      throw Exception('Sesi login telah berakhir.');
    }

    if (response.statusCode != 200) {
      throw Exception(
        responseData['message']?.toString() ?? 'Gagal mengambil data tugas.',
      );
    }

    final List<dynamic> tugasData = responseData['tugas'] is List
        ? responseData['tugas'] as List<dynamic>
        : [];

    final List<dynamic> quizData = responseData['quiz'] is List
        ? responseData['quiz'] as List<dynamic>
        : [];

    return TugasResponse(
      tugas: tugasData
          .whereType<Map<String, dynamic>>()
          .map(TugasModel.fromJson)
          .toList(),
      quiz: quizData
          .whereType<Map<String, dynamic>>()
          .map(QuizModel.fromJson)
          .toList(),
    );
  }
}
