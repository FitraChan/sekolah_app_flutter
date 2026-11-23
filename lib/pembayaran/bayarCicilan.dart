import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:sekolah_app/core/api.dart';
import 'package:shared_preferences/shared_preferences.dart';

class InputCicilan extends StatefulWidget {
  const InputCicilan({super.key});

  @override
  State<InputCicilan> createState() => _InputCicilanState();
}

class _InputCicilanState extends State<InputCicilan> {
  final _formKey = GlobalKey<FormState>();

  final _tanggalController = TextEditingController();
  final _kwitansiController = TextEditingController();
  final _keteranganController = TextEditingController();

  List<dynamic> _daftarBank = [];

  int? _bankPengirim;
  int? _bankPenerima;

  bool _loadingBank = false;

  final Map<String, TextEditingController> _nominalController = {
    'jml_dpp': TextEditingController(text: '0'),
    'jml_seragam': TextEditingController(text: '0'),
    'jml_spp': TextEditingController(text: '0'),
    'jml_tabungan': TextEditingController(text: '0'),
    'jml_osis': TextEditingController(text: '0'),
    'jml_lain': TextEditingController(text: '0'),
  };

  DateTime _tanggalBayar = DateTime.now();

  PlatformFile? _buktiBayar;

  bool _isLoading = false;

  final DateFormat _dateFormat = DateFormat('dd-MM-yyyy');

  static const Color _primary = Color(0xFF02BC9C);

  @override
  void initState() {
    super.initState();
    _loadBank();

    _tanggalController.text = _dateFormat.format(_tanggalBayar);
  }

  @override
  void dispose() {
    _tanggalController.dispose();
    _kwitansiController.dispose();
    _keteranganController.dispose();

    for (final controller in _nominalController.values) {
      controller.dispose();
    }

    super.dispose();
  }

  Widget _buildBankDropdown({
    required String label,
    required String hint,
    required int? value,
    required ValueChanged<int?> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(label),
        const SizedBox(height: 8),

        DropdownButtonFormField<int>(
          value: value,
          isExpanded: true,
          decoration: _inputDecoration(
            hintText: hint,
            prefixIcon: Icons.account_balance_rounded,
          ),
          items: _daftarBank.map<DropdownMenuItem<int>>((bank) {
            return DropdownMenuItem<int>(
              value: int.parse(bank['id'].toString()),
              child: Text(
                bank['nama_bank'].toString(),
                overflow: TextOverflow.ellipsis,
              ),
            );
          }).toList(),
          onChanged: _isLoading || _loadingBank ? null : onChanged,
          validator: (value) {
            if (value == null) {
              return 'Pilih $label';
            }
            return null;
          },
        ),
      ],
    );
  }

  Future<void> _loadBank() async {
    if (!mounted) return;

    setState(() {
      _loadingBank = true;
    });

    try {
      final response = await Network().getData_get('bank');

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);

        if (mounted) {
          setState(() {
            _daftarBank = data;
          });
        }
      } else {
        debugPrint('Gagal mengambil bank. Status: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('Gagal mengambil data bank: $e');
    } finally {
      if (mounted) {
        setState(() {
          _loadingBank = false;
        });
      }
    }
  }

  // =========================================================
  // PILIH TANGGAL
  // =========================================================

  Future<void> _pilihTanggal() async {
    final tanggal = await showDatePicker(
      context: context,
      initialDate: _tanggalBayar,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: Theme.of(
            context,
          ).copyWith(colorScheme: const ColorScheme.light(primary: _primary)),
          child: child!,
        );
      },
    );

    if (tanggal == null || !mounted) return;

    setState(() {
      _tanggalBayar = tanggal;
      _tanggalController.text = _dateFormat.format(tanggal);
    });
  }

  // =========================================================
  // PILIH BUKTI BAYAR
  // =========================================================

  Future<void> _pilihBuktiBayar() async {
    final FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
      allowMultiple: false,
    );

    if (result == null || result.files.isEmpty) return;

    final file = result.files.first;

    if (file.size > 2 * 1024 * 1024) {
      _showMessage('Ukuran file maksimal 2 MB.', error: true);
      return;
    }

    setState(() {
      _buktiBayar = file;
    });

    debugPrint('Nama file: ${file.name}');
    debugPrint('Bytes: ${file.bytes?.length}');
  }

  // =========================================================
  // NOMINAL
  // =========================================================

  int _getNominal(String key) {
    final value = _nominalController[key]!.text.replaceAll(
      RegExp(r'[^0-9]'),
      '',
    );

    return int.tryParse(value) ?? 0;
  }

  int get _totalPembayaran {
    return _nominalController.keys.fold(
      0,
      (total, key) => total + _getNominal(key),
    );
  }

  // =========================================================
  // SIMPAN PEMBAYARAN
  // =========================================================

  Future<void> _simpanCicilan() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final prefs = await SharedPreferences.getInstance();

    final String? token = prefs.getString('token');

    FocusScope.of(context).unfocus();

    setState(() {
      _isLoading = true;
    });

    try {
      final Map<String, String> dataCicilan = {
        'tgl_bayar': DateFormat('yyyy-MM-dd').format(_tanggalBayar),
        'no_kwitansi': _kwitansiController.text.trim(),
        'keterangan': _keteranganController.text.trim(),
        'jml_dpp': _getNominal('jml_dpp').toString(),
        'jml_seragam': _getNominal('jml_seragam').toString(),
        'jml_spp': _getNominal('jml_spp').toString(),
        'jml_tabungan': _getNominal('jml_tabungan').toString(),
        'jml_osis': _getNominal('jml_osis').toString(),
        'jml_lain': _getNominal('jml_lain').toString(),
        'bank_pengirim': _bankPengirim.toString(),
        'bank_penerima': _bankPenerima.toString(),
      };

      final response = await Network().postMultipart(
        addr: 'simpanCicilan',
        token: token.toString(),
        fields: dataCicilan,
        fileField: 'bukti_bayar',
        filePath: _buktiBayar?.path,
        fileBytes: _buktiBayar?.bytes,
        fileName: _buktiBayar?.name,
      );

      debugPrint('Response cicilan: $response');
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
                  'Transaksi berhasil dikirim.',
            ),
            backgroundColor: const Color(0xFF16A34A),
          ),
        );
      } else if (response.statusCode == 401) {
        throw Exception('Sesi login telah berakhir. Silakan login kembali.');
      } else {
        throw Exception(
          responseData['message']?.toString() ??
              'Gagal mengirim Transaksi. Kode: ${response.statusCode}',
        );
      }
    } catch (e) {
      debugPrint('Error simpan cicilan: $e');

      if (mounted) {
        _showMessage(e.toString(), error: true);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _showMessage(String message, {bool error = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error
            ? const Color(0xFFEF4444)
            : const Color(0xFF10B981),
      ),
    );
  }

  // =========================================================
  // INPUT NOMINAL
  // =========================================================

  Widget _buildNominalField(String label, String key) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(label),
        const SizedBox(height: 8),
        TextFormField(
          controller: _nominalController[key],
          enabled: !_isLoading,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            RupiahInputFormatter(),
          ],
          decoration: _inputDecoration(
            hintText: '0',
            prefixIcon: Icons.payments_outlined,
            prefixText: 'Rp ',
          ),
        ),
      ],
    );
  }

  // =========================================================
  // LABEL
  // =========================================================

  Widget _buildLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: Color(0xFF374151),
      ),
    );
  }

  // =========================================================
  // INPUT DECORATION
  // =========================================================

  InputDecoration _inputDecoration({
    required String hintText,
    required IconData prefixIcon,
    IconData? suffixIcon,
    String? prefixText,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 13),
      prefixIcon: Icon(prefixIcon, color: const Color(0xFF64748B), size: 20),
      suffixIcon: suffixIcon == null
          ? null
          : Icon(suffixIcon, color: const Color(0xFF64748B)),
      prefixText: prefixText,
      prefixStyle: const TextStyle(
        color: Color(0xFF111827),
        fontWeight: FontWeight.w600,
      ),
      filled: true,
      fillColor: const Color(0xFFF9FAFB),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFD1D5DB)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFD1D5DB)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFEF4444)),
      ),
    );
  }

  // =========================================================
  // BUILD
  // =========================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text(
          'Input Pembayaran Cicilan',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF111827),
        elevation: 0,
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE5E7EB)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0D000000),
                    blurRadius: 12,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // HEADER

                  const Row(
                    children: [
                      Icon(
                        Icons.receipt_long_rounded,
                        color: _primary,
                        size: 25,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Form Pembayaran Cicilan',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF111827),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  const Text(
                    'Lengkapi informasi pembayaran cicilan siswa.',
                    style: TextStyle(color: Color(0xFF6B7280), fontSize: 13),
                  ),

                  const SizedBox(height: 24),

                  // TANGGAL
                  _buildLabel('Tanggal Bayar'),

                  const SizedBox(height: 8),

                  TextFormField(
                    controller: _tanggalController,
                    readOnly: true,
                    onTap: _isLoading ? null : _pilihTanggal,
                    decoration: _inputDecoration(
                      hintText: 'Pilih tanggal bayar',
                      prefixIcon: Icons.calendar_month_rounded,
                      suffixIcon: Icons.arrow_drop_down_rounded,
                    ),
                  ),

                  // KWITANSI
                  const SizedBox(height: 18),

                  // BANK PENGIRIM
                  _buildBankDropdown(
                    label: 'Bank Pengirim',
                    hint: 'Pilih bank pengirim',
                    value: _bankPengirim,
                    onChanged: (value) {
                      setState(() {
                        _bankPengirim = value;
                      });
                    },
                  ),

                  const SizedBox(height: 18),

                  // BANK PENERIMA
                  _buildBankDropdown(
                    label: 'Bank Penerima',
                    hint: 'Pilih bank penerima',
                    value: _bankPenerima,
                    onChanged: (value) {
                      setState(() {
                        _bankPenerima = value;
                      });
                    },
                  ),

                  const SizedBox(height: 18),

                  _buildLabel('No Kwitansi'),
                  const SizedBox(height: 8),

                  TextFormField(
                    controller: _kwitansiController,
                    enabled: !_isLoading,
                    decoration: _inputDecoration(
                      hintText: 'Masukkan nomor kwitansi',
                      prefixIcon: Icons.confirmation_number_outlined,
                    ),
                  ),

                  const SizedBox(height: 18),

                  // KETERANGAN
                  _buildLabel('Keterangan'),

                  const SizedBox(height: 8),

                  TextFormField(
                    controller: _keteranganController,
                    enabled: !_isLoading,
                    minLines: 3,
                    maxLines: 4,
                    decoration: _inputDecoration(
                      hintText: 'Masukkan keterangan',
                      prefixIcon: Icons.notes_rounded,
                    ).copyWith(alignLabelWithHint: true),
                  ),

                  const SizedBox(height: 22),

                  // BUKTI BAYAR
                  _buildLabel('Bukti Bayar'),

                  const SizedBox(height: 8),

                  InkWell(
                    onTap: _isLoading ? null : _pilihSumberBukti,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0FDFA),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _primary, width: 1.2),
                      ),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.cloud_upload_outlined,
                            size: 38,
                            color: _primary,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _buktiBayar == null
                                ? 'Klik untuk upload bukti bayar'
                                : _buktiBayar!.name,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF374151),
                            ),
                          ),
                          const SizedBox(height: 5),
                          const Text(
                            'JPG, JPEG, PNG atau PDF (Maksimal 2 MB)',
                            style: TextStyle(
                              fontSize: 11,
                              color: Color(0xFF6B7280),
                            ),
                          ),
                          if (_buktiBayar != null) ...[
                            const SizedBox(height: 10),
                            TextButton.icon(
                              onPressed: () {
                                setState(() {
                                  _buktiBayar = null;
                                });
                              },
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.red,
                              ),
                              label: const Text(
                                'Hapus file',
                                style: TextStyle(color: Colors.red),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // RINCIAN PEMBAYARAN
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0FDFA),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFCCFBF1)),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.account_balance_wallet_rounded,
                          color: _primary,
                        ),
                        SizedBox(width: 10),
                        Text(
                          'Rincian Pembayaran',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: Color(0xFF115E59),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  // DPP DAN SERAGAM
                  Row(
                    children: [
                      Expanded(child: _buildNominalField('DPP', 'jml_dpp')),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildNominalField('Seragam', 'jml_seragam'),
                      ),
                    ],
                  ),

                  const SizedBox(height: 18),

                  // SPP DAN TABUNGAN
                  Row(
                    children: [
                      Expanded(child: _buildNominalField('SPP', 'jml_spp')),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildNominalField('Tabungan', 'jml_tabungan'),
                      ),
                    ],
                  ),

                  const SizedBox(height: 18),

                  // OSIS DAN LAINNYA
                  Row(
                    children: [
                      Expanded(child: _buildNominalField('OSIS', 'jml_osis')),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildNominalField('Lainnya', 'jml_lain'),
                      ),
                    ],
                  ),

                  const SizedBox(height: 22),

                  // TOTAL
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Total Pembayaran',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF475569),
                            ),
                          ),
                        ),
                        Text(
                          NumberFormat.currency(
                            locale: 'id_ID',
                            symbol: 'Rp ',
                            decimalDigits: 0,
                          ).format(_totalPembayaran),
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: _primary,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),

                  // TOMBOL
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _isLoading
                              ? null
                              : () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(50),
                            foregroundColor: const Color(0xFF475569),
                            side: const BorderSide(color: Color(0xFFD1D5DB)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text('Batal'),
                        ),
                      ),

                      const SizedBox(width: 12),

                      Expanded(
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _simpanCicilan,
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size.fromHeight(50),
                            backgroundColor: const Color(0xFF059669),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.save_rounded, size: 19),
                                    SizedBox(width: 7),
                                    Text('Simpan'),
                                  ],
                                ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _pilihSumberBukti() async {
    if (_isLoading) return;

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Pilih Bukti Pembayaran',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 20),

                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFCCFBF1),
                    child: Icon(Icons.camera_alt, color: Color(0xFF059669)),
                  ),
                  title: const Text('Ambil Foto Kamera'),
                  subtitle: const Text('Foto bukti pembayaran langsung'),
                  onTap: () {
                    Navigator.pop(context);
                    _ambilFotoKamera();
                  },
                ),

                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFDBEAFE),
                    child: Icon(Icons.photo_library, color: Colors.blue),
                  ),
                  title: const Text('Pilih dari Galeri'),
                  subtitle: const Text('Gunakan foto yang tersimpan'),
                  onTap: () {
                    Navigator.pop(context);
                    _pilihBuktiBayar();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _ambilFotoKamera() async {
    try {
      final ImagePicker picker = ImagePicker();

      final XFile? foto = await picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
        maxWidth: 1600,
      );

      if (foto == null) return;

      final int ukuran = await foto.length();

      if (ukuran > 2 * 1024 * 1024) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ukuran foto maksimal 2 MB'),
            backgroundColor: Colors.red,
          ),
        );

        return;
      }

      setState(() {
        _buktiBayar = PlatformFile(
          name: foto.name,
          size: ukuran,
          path: foto.path,
        );
      });
    } catch (e) {
      debugPrint('Error kamera: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengambil foto: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _ambilDariGaleri() async {
    try {
      final ImagePicker picker = ImagePicker();

      final XFile? foto = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1600,
      );

      if (foto == null) return;

      final int ukuran = await foto.length();

      if (ukuran > 2 * 1024 * 1024) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ukuran foto maksimal 2 MB'),
            backgroundColor: Colors.red,
          ),
        );

        return;
      }

      setState(() {
        _buktiBayar = PlatformFile(
          name: foto.name,
          size: ukuran,
          path: foto.path,
        );
      });
    } catch (e) {
      debugPrint('Error galeri: $e');
    }
  }
}

// =============================================================
// FORMAT RUPIAH
// =============================================================

class RupiahInputFormatter extends TextInputFormatter {
  final NumberFormat _formatter = NumberFormat.decimalPattern('id_ID');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final angka = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');

    if (angka.isEmpty) {
      return const TextEditingValue();
    }

    final value = int.tryParse(angka) ?? 0;
    final hasil = _formatter.format(value);

    return TextEditingValue(
      text: hasil,
      selection: TextSelection.collapsed(offset: hasil.length),
    );
  }
}
