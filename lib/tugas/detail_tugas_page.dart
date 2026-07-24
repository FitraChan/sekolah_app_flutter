import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:sekolah_app/core/api.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DetailTugasPage extends StatefulWidget {
  final int transAjarId;

  const DetailTugasPage({super.key, required this.transAjarId});

  @override
  State<DetailTugasPage> createState() => _DetailTugasPageState();
}

class _DetailTugasPageState extends State<DetailTugasPage> {
  // static const String baseUrl = '';

  bool _isLoading = true;
  String? _errorMessage;

  Map<String, dynamic>? _isi;
  Map<String, dynamic>? _detTransAjar;
  List<dynamic> _menuMateri = [];

  @override
  void initState() {
    super.initState();
    _ambilDetailTugas();
  }

  String formatTanggalJam(String? tanggal) {
    if (tanggal == null || tanggal.isEmpty) return '-';

    try {
      final DateTime date = DateTime.parse(tanggal).toLocal();

      return DateFormat('dd-MM-yyyy HH:mm').format(date);
    } catch (e) {
      return tanggal;
    }
  }

  Future<void> _ambilDetailTugas() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    var baseUrl = "transkelas/${widget.transAjarId}";
    try {
      final response = await Network().getData_get(baseUrl);
      final dynamic decoded = jsonDecode(response.body);

      // print(decoded);

      if (decoded is! Map<String, dynamic>) {
        throw Exception('Respons server tidak valid.');
      }

      if (response.statusCode == 401) {
        throw Exception('Sesi login telah berakhir.');
      }

      if (response.statusCode != 200) {
        throw Exception(
          decoded['message']?.toString() ?? 'Gagal mengambil detail tugas.',
        );
      }

      if (!mounted) return;

      setState(() {
        _isi = decoded['isi'] is Map
            ? Map<String, dynamic>.from(decoded['isi'])
            : null;

        _detTransAjar = decoded['detTransAjar'] is Map
            ? Map<String, dynamic>.from(decoded['detTransAjar'])
            : null;

        _menuMateri = decoded['menumateri'] is List
            ? decoded['menumateri'] as List<dynamic>
            : [];

        _isLoading = false;
      });

      _isiJawabanLama();
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = error.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  String _textValue(String key, {String defaultValue = '-'}) {
    final dynamic value = _isi?[key];

    if (value == null || value.toString().trim().isEmpty) {
      return defaultValue;
    }

    return value.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Detail Tugas'),
        actions: [
          IconButton(
            onPressed: _isLoading ? null : _ambilDetailTugas,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                size: 64,
                color: Colors.redAccent,
              ),
              const SizedBox(height: 16),
              Text(_errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: _ambilDetailTugas,
                icon: const Icon(Icons.refresh),
                label: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    if (_isi == null) {
      return const Center(child: Text('Data tugas tidak ditemukan.'));
    }

    return RefreshIndicator(
      onRefresh: _ambilDetailTugas,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          _buildInformasiMateri(),
          const SizedBox(height: 16),

          if (_textValue('url_video', defaultValue: '').isNotEmpty) ...[
            _buildVideoMateri(),
            const SizedBox(height: 16),
          ],

          _buildInformasiTugas(),
          const SizedBox(height: 16),
          _buildFormJawaban(),
          const SizedBox(height: 16),
          _buildStatusJawaban(),
          const SizedBox(height: 16),
          _buildMenuMateri(),
        ],
      ),
    );
  }

  final TextEditingController _jawabanController = TextEditingController();

  PlatformFile? _fileJawaban;
  bool _sedangMengirim = false;

  bool _masihBisaSubmit(String tanggalBatas) {
    if (tanggalBatas.trim().isEmpty) {
      return false;
    }

    try {
      final DateTime batasSubmit = DateTime.parse(tanggalBatas).toLocal();

      final DateTime sekarang = DateTime.now();

      return sekarang.isBefore(batasSubmit) ||
          sekarang.isAtSameMomentAs(batasSubmit);
    } catch (e) {
      debugPrint('Format tanggal tidak valid: $tanggalBatas');

      return false;
    }
  }

  void _isiJawabanLama() {
    final dynamic jawaban = _detTransAjar?['jawaban_tugas'];

    _jawabanController.text = jawaban?.toString() ?? '';
  }

  Future<void> _kirimJawaban() async {
    final String jawaban = _jawabanController.text.trim();

    if (jawaban.isEmpty && _fileJawaban == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Isi jawaban atau pilih file terlebih dahulu.'),
          backgroundColor: Color(0xFFDC2626),
        ),
      );
      return;
    }

    final String batasSubmit = _textValue('tgl_batas_submit', defaultValue: '');

    if (!_masihBisaSubmit(batasSubmit)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Batas waktu pengumpulan tugas telah berakhir.'),
          backgroundColor: Color(0xFFDC2626),
        ),
      );
      return;
    }

    setState(() {
      _sedangMengirim = true;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final String? token = prefs.getString('token');

      final response = await Network().postMultipart(
        addr: 'simpantugas',
        token: token.toString(),
        fields: {
          'idtransajar': widget.transAjarId.toString(),
          'jawaban_tugas': jawaban,
        },
        fileField: 'file_jawaban',
        filePath: _fileJawaban?.path,
        fileBytes: _fileJawaban?.bytes,
        fileName: _fileJawaban?.name,
      );

      Map<String, dynamic> responseData = {};

      print(response.body);

      if (response.body.isNotEmpty) {
        try {
          final dynamic decoded = jsonDecode(response.body);

          if (decoded is Map<String, dynamic>) {
            responseData = decoded;
          }
        } catch (_) {
          throw Exception('Respons server bukan JSON: ${response.body}');
        }
      }

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              responseData['message']?.toString() ??
                  'Jawaban berhasil dikirim.',
            ),
            backgroundColor: const Color(0xFF16A34A),
          ),
        );

        setState(() {
          _fileJawaban = null;
        });

        await _ambilDetailTugas();
      } else if (response.statusCode == 401) {
        throw Exception('Sesi login telah berakhir. Silakan login kembali.');
      } else {
        throw Exception(
          responseData['message']?.toString() ??
              'Gagal mengirim jawaban. Kode: ${response.statusCode}',
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: const Color(0xFFDC2626),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _sedangMengirim = false;
        });
      }
    }
  }

  Widget _buildFormJawaban() {
    final String batasSubmit = _textValue('tgl_batas_submit', defaultValue: '');

    final bool masihBisaSubmit = _masihBisaSubmit(batasSubmit);

    final String fileJawabanLama =
        _detTransAjar?['url_jawaban_1']?.toString().trim() ?? '';

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.edit_document, color: Color(0xFF2563EB)),
                SizedBox(width: 10),
                Text(
                  'Jawaban Tugas',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ],
            ),

            const Divider(height: 28),

            const Text(
              'Jawaban',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xFF334155),
              ),
            ),

            const SizedBox(height: 8),

            TextFormField(
              controller: _jawabanController,
              minLines: 5,
              maxLines: 8,
              enabled: masihBisaSubmit,
              decoration: InputDecoration(
                hintText: 'Tuliskan jawaban tugas di sini...',
                hintStyle: const TextStyle(color: Color(0xFF94A3B8)),
                filled: true,
                fillColor: masihBisaSubmit
                    ? const Color(0xFFF8FAFC)
                    : const Color(0xFFF1F5F9),
                contentPadding: const EdgeInsets.all(14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: Color(0xFF2563EB),
                    width: 1.5,
                  ),
                ),
              ),
            ),

            if (fileJawabanLama.isNotEmpty) ...[
              const SizedBox(height: 18),

              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFBFDBFE)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.insert_drive_file_outlined,
                      color: Color(0xFF2563EB),
                    ),

                    const SizedBox(width: 10),

                    const Expanded(
                      child: Text(
                        'File jawaban yang sudah dikirim',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1E3A8A),
                        ),
                      ),
                    ),

                    TextButton(
                      onPressed: () {
                        _bukaFileJawaban(fileJawabanLama);
                      },
                      child: const Text('Lihat'),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 18),

            const Text(
              'Lampiran jawaban',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xFF334155),
              ),
            ),

            const SizedBox(height: 8),

            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: masihBisaSubmit ? _pilihFileJawaban : null,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFCBD5E1)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.attach_file, color: Color(0xFF64748B)),

                    const SizedBox(width: 10),

                    Expanded(
                      child: Text(
                        _fileJawaban?.name ?? 'Pilih file jawaban',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _fileJawaban == null
                              ? const Color(0xFF64748B)
                              : const Color(0xFF0F172A),
                          fontWeight: _fileJawaban == null
                              ? FontWeight.normal
                              : FontWeight.w600,
                        ),
                      ),
                    ),

                    if (_fileJawaban != null)
                      IconButton(
                        onPressed: () {
                          setState(() {
                            _fileJawaban = null;
                          });
                        },
                        icon: const Icon(Icons.close, color: Color(0xFFDC2626)),
                      )
                    else
                      const Icon(
                        Icons.upload_file_outlined,
                        color: Color(0xFF2563EB),
                      ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 18),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: masihBisaSubmit
                    ? const Color(0xFFFFFBEB)
                    : const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: masihBisaSubmit
                      ? const Color(0xFFFDE68A)
                      : const Color(0xFFFECACA),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    masihBisaSubmit
                        ? Icons.schedule_outlined
                        : Icons.lock_clock_outlined,
                    size: 20,
                    color: masihBisaSubmit
                        ? const Color(0xFFD97706)
                        : const Color(0xFFDC2626),
                  ),

                  const SizedBox(width: 10),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          masihBisaSubmit
                              ? 'Batas waktu pengumpulan'
                              : 'Waktu pengumpulan telah berakhir',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: masihBisaSubmit
                                ? const Color(0xFF92400E)
                                : const Color(0xFF991B1B),
                          ),
                        ),

                        if (batasSubmit.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            formatTanggalJam(batasSubmit),
                            style: TextStyle(
                              fontSize: 13,
                              color: masihBisaSubmit
                                  ? const Color(0xFF92400E)
                                  : const Color(0xFF991B1B),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),

            if (masihBisaSubmit) ...[
              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _sedangMengirim ? null : _kirimJawaban,
                  icon: _sedangMengirim
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send_outlined),
                  label: Text(
                    _sedangMengirim ? 'Mengirim jawaban...' : 'Kirim Jawaban',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: const Color(0xFF93C5FD),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _bukaFileJawaban(String? fileUrl) async {
    if (fileUrl == null || fileUrl.trim().isEmpty) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('File jawaban tidak tersedia.'),
          backgroundColor: Color(0xFFDC2626),
        ),
      );

      return;
    }

    try {
      String url = fileUrl.trim();

      // Jika API hanya mengirim path relatif
      if (!url.startsWith('http://') && !url.startsWith('https://')) {
        final String baseUrl = apiUrl.replaceAll(RegExp(r'/api/?$'), '');

        url = '$baseUrl/${url.replaceFirst(RegExp(r'^/+'), '')}';
      }

      final Uri uri = Uri.parse(url);

      if (!uri.hasScheme || (uri.scheme != 'http' && uri.scheme != 'https')) {
        throw Exception('URL file jawaban tidak valid.');
      }

      final bool berhasilDibuka = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!berhasilDibuka) {
        throw Exception('File jawaban tidak dapat dibuka.');
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: const Color(0xFFDC2626),
        ),
      );
    }
  }

  Future<void> _pilihFileJawaban() async {
    final FilePickerResult? result = await FilePicker.platform.pickFiles(
      allowMultiple: false,
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx', 'jpg', 'jpeg', 'png'],
    );

    if (result == null || result.files.isEmpty) return;

    setState(() {
      _fileJawaban = result.files.first;
    });
  }

  Widget _buildVideoMateri() {
    final String urlVideo = _textValue('url_video', defaultValue: '');

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.play_circle_outline, color: Color(0xFFDC2626)),
                SizedBox(width: 10),
                Text(
                  'Video Pembelajaran',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ],
            ),

            const Divider(height: 28),

            Text(
              urlVideo,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Color(0xFF64748B)),
            ),

            const SizedBox(height: 16),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _bukaVideo,
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('Tonton Video'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFDC2626),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _bukaVideo() async {
    final String urlVideo = _textValue('url_video', defaultValue: '').trim();

    if (urlVideo.isEmpty) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('URL video tidak tersedia.')),
      );
      return;
    }

    final Uri? uri = Uri.tryParse(urlVideo);

    if (uri == null ||
        !uri.hasScheme ||
        (uri.scheme != 'http' && uri.scheme != 'https')) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('URL video tidak valid.')));
      return;
    }

    final bool berhasilDibuka = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );

    if (!berhasilDibuka && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Video tidak dapat dibuka.')),
      );
    }
  }

  Widget _buildInformasiMateri() {
    final String judulMateri = _textValue('judul_materi', defaultValue: '');

    final String isiMateri = _textValue('isi_materi', defaultValue: '');

    final String urlMateri = _textValue('url_materi_1', defaultValue: '');

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.menu_book_outlined, color: Color(0xFF16A34A)),
                SizedBox(width: 10),
                Text(
                  'Materi Pembelajaran',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ],
            ),

            const Divider(height: 28),

            if (judulMateri.isNotEmpty) ...[
              Text(
                judulMateri,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                ),
              ),
            ] else ...[
              const Text(
                'Judul materi belum tersedia.',
                style: TextStyle(color: Color(0xFF64748B)),
              ),
            ],

            if (isiMateri.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                isiMateri,
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.5,
                  color: Color(0xFF475569),
                ),
              ),
            ],

            if (urlMateri.isNotEmpty) ...[
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _downloadMateri,
                  icon: const Icon(Icons.download_outlined),
                  label: const Text('Download Materi'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF16A34A),
                    side: const BorderSide(color: Color(0xFF16A34A)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _downloadMateri() async {
    final String filePath = _getFileUrlMateri();

    if (filePath.isEmpty) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('File materi tidak tersedia.')),
      );

      return;
    }

    final String fileUrl;

    if (filePath.startsWith('http://') || filePath.startsWith('https://')) {
      fileUrl = filePath;
    } else {
      final String path = filePath.startsWith('/')
          ? filePath.substring(1)
          : filePath;

      fileUrl = 'https://sekolah.mbcconsulting.id/storage/$path';
    }

    final Uri? uri = Uri.tryParse(fileUrl);

    if (uri == null) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Alamat file materi tidak valid.')),
      );

      return;
    }

    final bool berhasil = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );

    if (!berhasil && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('File materi tidak dapat dibuka.')),
      );
    }
  }

  Widget _buildInformasiTugas() {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.assignment_outlined, color: Color(0xFF2563EB)),
                SizedBox(width: 10),
                Text(
                  'Informasi Tugas',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ],
            ),

            const Divider(height: 28),

            Text(
              _textValue('judul_tugas', defaultValue: 'Tugas siswa'),
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0F172A),
              ),
            ),

            const SizedBox(height: 12),

            Text(
              _textValue(
                'isi_tugas',
                defaultValue: 'Tidak ada deskripsi tugas.',
              ),
              style: const TextStyle(
                fontSize: 15,
                height: 1.5,
                color: Color(0xFF475569),
              ),
            ),

            const SizedBox(height: 18),

            _buildInfoRow(
              icon: Icons.calendar_today_outlined,
              label: 'Tanggal tugas',
              value: _textValue('tgl_tugas'),
            ),

            const SizedBox(height: 10),

            _buildInfoRow(
              icon: Icons.schedule_outlined,
              label: 'Batas pengumpulan',
              value: formatTanggalJam(_textValue('tgl_batas_submit')),
              valueColor: const Color(0xFFDC2626),
            ),

            if (_textValue('url_tugas', defaultValue: '').isNotEmpty) ...[
              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _downloadTugas,
                  icon: const Icon(Icons.download_outlined),
                  label: const Text('Download Tugas'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  static const String apiUrl = 'https://sekolah.mbcconsulting.id/';

  String _getFileUrl() {
    final String filePath = _textValue('url_tugas', defaultValue: '').trim();

    if (filePath.isEmpty) {
      return '';
    }

    // Jika API sudah memberikan URL lengkap
    if (filePath.startsWith('http://') || filePath.startsWith('https://')) {
      return filePath;
    }

    // Menghindari double slash
    final String path = filePath.startsWith('/')
        ? filePath.substring(1)
        : filePath;

    return '$apiUrl/$path';
  }

  String _getFileUrlMateri() {
    final String filePath = _textValue('url_materi_1', defaultValue: '').trim();

    if (filePath.isEmpty) {
      return '';
    }

    // Jika API sudah memberikan URL lengkap
    if (filePath.startsWith('http://') || filePath.startsWith('https://')) {
      return filePath;
    }

    // Menghindari double slash
    final String path = filePath.startsWith('/')
        ? filePath.substring(1)
        : filePath;

    return '$apiUrl/$path';
  }

  Future<void> _downloadTugas() async {
    final String fileUrl = _getFileUrl();

    if (fileUrl.isEmpty) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('File tugas tidak tersedia.'),
          backgroundColor: Colors.red,
        ),
      );

      return;
    }

    final Uri? uri = Uri.tryParse(fileUrl);

    if (uri == null || !uri.hasScheme) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('URL file tugas tidak valid.'),
          backgroundColor: Colors.red,
        ),
      );

      return;
    }

    final bool berhasil = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );

    if (!berhasil && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('File tugas tidak dapat dibuka.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _buildStatusJawaban() {
    final bool sudahSubmit = _detTransAjar?['tgl_submit'] != null;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Status Pengumpulan',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: sudahSubmit
                    ? const Color(0xFFDCFCE7)
                    : const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    sudahSubmit
                        ? Icons.check_circle_outline
                        : Icons.pending_actions_outlined,
                    color: sudahSubmit
                        ? const Color(0xFF16A34A)
                        : const Color(0xFFD97706),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      sudahSubmit
                          ? 'Tugas sudah dikumpulkan'
                          : 'Tugas belum dikumpulkan',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: sudahSubmit
                            ? const Color(0xFF166534)
                            : const Color(0xFF92400E),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_detTransAjar != null) ...[
              const SizedBox(height: 16),
              _buildInfoRow(
                icon: Icons.access_time,
                label: 'Tanggal submit',
                value: formatTanggalJam(
                  _detTransAjar?['tgl_submit']?.toString() ?? '-',
                ),
              ),
              const SizedBox(height: 10),
              _buildInfoRow(
                icon: Icons.grade_outlined,
                label: 'Skor',
                value: _detTransAjar?['skor']?.toString() ?? '-',
              ),
              if (_detTransAjar?['jawaban_tugas'] != null) ...[
                const SizedBox(height: 14),
                const Text(
                  'Jawaban',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                Text(
                  _detTransAjar!['jawaban_tugas'].toString(),
                  style: const TextStyle(color: Color(0xFF475569), height: 1.5),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMenuMateri() {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Daftar Pertemuan',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 14),
            if (_menuMateri.isEmpty)
              const Text(
                'Belum ada materi atau pertemuan.',
                style: TextStyle(color: Color(0xFF64748B)),
              )
            else
              ..._menuMateri.map((item) {
                final Map<String, dynamic> materi = Map<String, dynamic>.from(
                  item as Map,
                );

                final bool sedangDibuka =
                    materi['id'].toString() == widget.transAjarId.toString();

                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: sedangDibuka
                        ? const Color(0xFFDBEAFE)
                        : const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: sedangDibuka
                          ? const Color(0xFF2563EB)
                          : const Color(0xFFE2E8F0),
                    ),
                  ),
                  child: ListTile(
                    leading: CircleAvatar(
                      child: Text(materi['idpertemuan']?.toString() ?? '-'),
                    ),
                    title: Text(
                      'Pertemuan '
                      '${materi['idpertemuan'] ?? '-'}',
                    ),
                    subtitle: Text(
                      sedangDibuka ? 'Sedang dibuka' : 'Lihat detail pertemuan',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: sedangDibuka
                        ? null
                        : () {
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                builder: (_) => DetailTugasPage(
                                  transAjarId: int.parse(
                                    materi['id'].toString(),
                                  ),
                                ),
                              ),
                            );
                          },
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: const Color(0xFF64748B)),
        const SizedBox(width: 10),
        SizedBox(
          width: 130,
          child: Text(label, style: const TextStyle(color: Color(0xFF64748B))),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: valueColor ?? const Color(0xFF0F172A),
            ),
          ),
        ),
      ],
    );
  }
}
