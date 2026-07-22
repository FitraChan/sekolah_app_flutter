import 'dart:convert';

import 'package:sekolah_app/core/api.dart';
import 'package:sekolah_app/pembayaran/pembayaranModel.dart';

class PembayaranService {
  static const String baseUrl = 'pembayaran';

  Future<PembayaranResponse> getPembayaranSiswa() async {
    final response = await Network().getData_get(baseUrl);
    final Map<String, dynamic> body;

    try {
      body = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      throw Exception('Response server tidak valid.');
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return PembayaranResponse.fromJson(body);
    } else {
      print(response.body);
    }

    throw Exception(
      body['message']?.toString() ?? 'Gagal mengambil data pembayaran.',
    );
  }
}
