import 'dart:convert';

import 'package:sekolah_app/core/api.dart';
import 'package:sekolah_app/pengumuman/pengumumanModel.dart';

class PengumumanService {
  static const String baseUrl = 'pengumuman';

  static Future<List<Pengumuman>> getPengumuman() async {
    final response = await Network().getData_get(baseUrl);

    if (response.statusCode != 200) {
      print(response.body);
      throw Exception('Gagal mengambil pengumuman. Status: ${response.body}');
    }

    final dynamic responseData = jsonDecode(response.body);

    if (responseData is! Map<String, dynamic>) {
      throw Exception('Format respons pengumuman tidak valid.');
    }

    /*
     * Jika Laravel menggunakan paginate():
     *
     * {
     *   "success": true,
     *   "data": {
     *      "current_page": 1,
     *      "data": [...]
     *   }
     * }
     */
    final dynamic dataUtama = responseData['data'];
    late final List<dynamic> daftar;

    if (dataUtama is Map<String, dynamic>) {
      daftar = dataUtama['data'] as List<dynamic>? ?? [];
    } else if (dataUtama is List<dynamic>) {
      daftar = dataUtama;
    } else {
      daftar = [];
    }

    return daftar
        .map((item) => Pengumuman.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }
}
