import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class Network {
  //if you are using android studio emulator, change localhost to 10.0.2.2
  var token;

  //var apiUrl = 'http://192.168.34.8/sekolah_app/api/';
  var apiUrl = 'https://aplikasisekolah.mbcconsulting.id/api/';

  var apiUrlLokal = 'http://192.168.34.6/kasir_api/public/api/';

  Future<void> _getToken() async {
    try {
      final SharedPreferences localStorage =
          await SharedPreferences.getInstance();

      var savedToken = localStorage.getString('token');

      if (savedToken == null || savedToken.isEmpty) {
        await _clearLocalStorage(localStorage);
        token = '';
        return;
      }

      token = savedToken;

      print('Token: $token');
    } catch (e) {
      print('Error get token: $e');

      final SharedPreferences localStorage =
          await SharedPreferences.getInstance();

      //   await _clearLocalStorage(localStorage);
      token = '';
    }
  }

  Future<void> _clearLocalStorage(SharedPreferences localStorage) async {
    await localStorage.remove('token');
    await localStorage.remove('user');
    await localStorage.remove('shift_id');
    await localStorage.remove('kategori');
    await localStorage.remove('pencarian');
    await localStorage.remove('stok');
    await localStorage.remove('kategoriDalamContainer');
  }

  Future<http.Response> postMultipart({
    required String addr,
    required String token,
    required Map<String, String> fields,
    String? fileField,
    String? filePath,
    Uint8List? fileBytes,
    String? fileName,
  }) async {
    var uri = apiUrl + addr;
    final Uri url = Uri.parse(uri);

    final request = http.MultipartRequest('POST', url);

    request.headers.addAll({
      'Authorization': 'Bearer $token',
      'Accept': 'application/json',
    });

    request.fields.addAll(fields);

    if (fileField != null && fileName != null) {
      if (fileBytes != null) {
        request.files.add(
          http.MultipartFile.fromBytes(
            fileField,
            fileBytes,
            filename: fileName,
          ),
        );
      } else if (filePath != null && filePath.isNotEmpty) {
        request.files.add(
          await http.MultipartFile.fromPath(
            fileField,
            filePath,
            filename: fileName,
          ),
        );
      }
    }

    final streamedResponse = await request.send();

    return http.Response.fromStream(streamedResponse);
  }

  authData(data, addr) async {
    var fullUrl = apiUrl + addr;
    return await http.post(
      Uri.parse(fullUrl),
      body: jsonEncode(data),
      headers: _setHeaders(),
    );
  }

  getData(addr) async {
    var fullUrl = apiUrl + addr;
    await _getToken();
    return await http.post(Uri.parse(fullUrl), headers: _setHeaders());
  }

  getData_post(data, addr) async {
    var fullUrl = apiUrl + addr;
    await _getToken();

    var response = await http.post(
      Uri.parse(fullUrl),
      body: jsonEncode(data),
      headers: _setHeaders(),
    );
    await _checkUnauthorized(response);

    return response;
  }

  getData_post_loka(data, addr) async {
    var fullUrl = apiUrlLokal + addr;
    await _getToken();

    var response = await http.post(
      Uri.parse(fullUrl),
      body: jsonEncode(data),
      headers: _setHeadersLokal(),
    );
    //await _checkUnauthorized(response);

    return response;
  }

  getData_get(addr) async {
    var fullUrl = apiUrl + addr;
    await _getToken();

    var response = await http.get(Uri.parse(fullUrl), headers: _setHeaders());

    await _checkUnauthorized(response);
    return response;
  }

  getData_get_loka(addr) async {
    var fullUrl = apiUrlLokal + addr;
    // await _getToken();

    var response = await http.get(
      Uri.parse(fullUrl),
      headers: _setHeadersLokal(),
    );

    await _checkUnauthorized(response);
    return response;
  }

  _setHeaders() => {
    'Content-type': 'application/json',
    'Accept': 'application/json',
    'Authorization': 'Bearer $token',
  };

  _setHeadersLokal() => {
    'Content-type': 'application/json',
    'Accept': 'application/json',
  };

  _checkUnauthorized(http.Response response) async {
    if (response.statusCode == 401) {
      //SharedPreferences localStorage = await SharedPreferences.getInstance();
      final prefs = await SharedPreferences.getInstance();

      await prefs.remove('token');
      await prefs.remove('user');
      await prefs.remove('shift_id');

      await prefs.remove('kategori');
      await prefs.remove('pencarian');
      await prefs.remove('stok');
      await prefs.remove('kategoriDalamContainer');
    }
  }
}
