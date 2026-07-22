import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:sekolah_app/core/api.dart';
import 'package:url_launcher/url_launcher.dart';

class ItemBayar {
  final int id;
  final String namaItem;

  const ItemBayar({required this.id, required this.namaItem});

  factory ItemBayar.fromJson(Map<String, dynamic> json) {
    return ItemBayar(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      namaItem: json['nama_item']?.toString() ?? '-',
    );
  }
}

class BayarTagihan extends StatefulWidget {
  final List<ItemBayar> itemBayar;

  const BayarTagihan({super.key, this.itemBayar = const []});

  @override
  State<BayarTagihan> createState() => _BayarTagihanState();
}

class _BayarTagihanState extends State<BayarTagihan> {
  final List<ItemBayar> _itemBayar = [];

  bool _isLoadingItem = true;
  String? _itemError;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _tanggalController = TextEditingController();
  final TextEditingController _nominalController = TextEditingController();
  final TextEditingController _keteranganController = TextEditingController();

  DateTime _tanggalTransaksi = DateTime.now();
  int? _selectedItemId;

  bool _isLoading = false;

  final DateFormat _dateFormat = DateFormat('dd-MM-yyyy HH:mm');

  @override
  void initState() {
    super.initState();
    _tanggalController.text = _dateFormat.format(_tanggalTransaksi);
    _getItemBayar();
  }

  Future<void> _getItemBayar() async {
    setState(() {
      _isLoadingItem = true;
      _itemError = null;
    });

    try {
      final response = await Network().getData_get('itemBayar');

      final dynamic decoded = jsonDecode(response.body);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        String message = 'Gagal mengambil item pembayaran.';

        if (decoded is Map<String, dynamic>) {
          message = decoded['message']?.toString() ?? message;
        }

        throw Exception(message);
      }

      List<dynamic> jsonItems = [];

      if (decoded is Map<String, dynamic>) {
        jsonItems = decoded['data'] as List<dynamic>? ?? [];
      } else if (decoded is List<dynamic>) {
        // Mendukung response langsung: response()->json($data)
        jsonItems = decoded;
      }

      final items = jsonItems
          .whereType<Map<String, dynamic>>()
          .map(ItemBayar.fromJson)
          .toList();

      if (!mounted) return;

      setState(() {
        _itemBayar
          ..clear()
          ..addAll(items);

        _isLoadingItem = false;
      });
    } on FormatException {
      if (!mounted) return;

      setState(() {
        _isLoadingItem = false;
        _itemError = 'Format response server tidak valid.';
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoadingItem = false;
        _itemError = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  void dispose() {
    _tanggalController.dispose();
    _nominalController.dispose();
    _keteranganController.dispose();
    super.dispose();
  }

  Future<void> _pilihTanggal() async {
    final DateTime? tanggal = await showDatePicker(
      context: context,
      initialDate: _tanggalTransaksi,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (tanggal == null || !mounted) return;

    final TimeOfDay? waktu = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_tanggalTransaksi),
    );

    if (waktu == null) return;

    final DateTime hasil = DateTime(
      tanggal.year,
      tanggal.month,
      tanggal.day,
      waktu.hour,
      waktu.minute,
    );

    setState(() {
      _tanggalTransaksi = hasil;
      _tanggalController.text = _dateFormat.format(hasil);
    });
  }

  Future<void> _simpanPembayaran() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _isLoading = true;
    });

    try {
      final String nominalBersih = _nominalController.text.replaceAll(
        RegExp(r'[^0-9]'),
        '',
      );

      final Map<String, dynamic> dataPembayaran = {
        'tgl_trans': DateFormat(
          'yyyy-MM-dd HH:mm:ss',
        ).format(_tanggalTransaksi),
        'item': _selectedItemId,
        'nominal': int.tryParse(nominalBersih) ?? 0,
        'comments': _keteranganController.text.trim(),
      };

      debugPrint('Data pembayaran: $dataPembayaran');

      final response = await Network().getData_post(
        dataPembayaran,
        'simpanIpaymu',
      );

      debugPrint('Status: ${response.statusCode}');
      debugPrint('Response: ${response.body}');

      Map<String, dynamic> responseData;

      try {
        responseData = jsonDecode(response.body) as Map<String, dynamic>;
      } catch (_) {
        throw Exception('Response server bukan JSON yang valid.');
      }

      // Laravel sebelumnya mengembalikan status 201.
      if (response.statusCode == 200 || response.statusCode == 201) {
        final dynamic data = responseData['data'];

        if (data is! Map) {
          throw Exception('Data transaksi tidak ditemukan.');
        }

        final String paymentUrl = data['payment_url']?.toString().trim() ?? '';

        if (paymentUrl.isEmpty) {
          throw Exception('URL pembayaran iPaymu tidak ditemukan.');
        }

        final Uri uri = Uri.parse(paymentUrl);

        if (!uri.hasScheme || (uri.scheme != 'http' && uri.scheme != 'https')) {
          throw Exception('URL pembayaran iPaymu tidak valid.');
        }

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Transaksi berhasil dibuat. Membuka iPaymu...'),
            backgroundColor: Color(0xFF10B981),
          ),
        );

        final bool berhasilDibuka = await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );

        if (!berhasilDibuka) {
          throw Exception('Halaman pembayaran iPaymu tidak dapat dibuka.');
        }

        if (!mounted) return;

        Navigator.pop(context);
      } else {
        String message =
            responseData['message']?.toString() ??
            'Gagal membuat transaksi pembayaran.';

        final dynamic errors = responseData['errors'];

        if (errors is Map && errors.isNotEmpty) {
          final dynamic errorPertama = errors.values.first;

          if (errorPertama is List && errorPertama.isNotEmpty) {
            message = errorPertama.first.toString();
          }
        }

        throw Exception(message);
      }
    } catch (error) {
      debugPrint('Error pembayaran: $error');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
          backgroundColor: const Color(0xFFEF4444),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _batal() {
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text(
          'Pembayaran iPaymu',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF111827),
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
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
                  const Row(
                    children: [
                      Icon(Icons.payments_rounded, color: Color(0xFF2563EB)),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Form Pembayaran iPaymu',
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
                    'Lengkapi data pembayaran siswa di bawah ini.',
                    style: TextStyle(color: Color(0xFF6B7280)),
                  ),

                  const SizedBox(height: 24),

                  if (_isLoading) ...[
                    const LinearProgressIndicator(),
                    const SizedBox(height: 20),
                  ],

                  _buildLabel('Tanggal Transaksi'),

                  const SizedBox(height: 8),

                  TextFormField(
                    controller: _tanggalController,
                    readOnly: true,
                    onTap: _isLoading ? null : _pilihTanggal,
                    decoration: _inputDecoration(
                      hintText: 'Pilih tanggal transaksi',
                      prefixIcon: Icons.calendar_month_rounded,
                      suffixIcon: Icons.arrow_drop_down_rounded,
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Tanggal transaksi wajib dipilih.';
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: 18),

                  _buildLabel('Item Pembayaran'),

                  const SizedBox(height: 8),

                  if (_isLoadingItem)
                    Container(
                      height: 56,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF9FAFB),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFD1D5DB)),
                      ),
                      child: const Row(
                        children: [
                          SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          SizedBox(width: 12),
                          Text('Mengambil item pembayaran...'),
                        ],
                      ),
                    )
                  else if (_itemError != null)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFFECACA)),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.error_outline_rounded,
                            color: Color(0xFFDC2626),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _itemError!,
                              style: const TextStyle(color: Color(0xFF991B1B)),
                            ),
                          ),
                          IconButton(
                            onPressed: _getItemBayar,
                            icon: const Icon(Icons.refresh_rounded),
                            tooltip: 'Muat ulang',
                          ),
                        ],
                      ),
                    )
                  else
                    DropdownButtonFormField<int>(
                      value: _selectedItemId,
                      isExpanded: true,
                      decoration: _inputDecoration(
                        hintText: '-- Pilih Item --',
                        prefixIcon: Icons.receipt_long_rounded,
                      ),
                      items: _itemBayar.map((item) {
                        return DropdownMenuItem<int>(
                          value: item.id,
                          child: Text(
                            item.namaItem,
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: _isLoading
                          ? null
                          : (value) {
                              setState(() {
                                _selectedItemId = value;
                              });
                            },
                      validator: (value) {
                        if (value == null) {
                          return 'Item pembayaran wajib dipilih.';
                        }

                        return null;
                      },
                    ),

                  const SizedBox(height: 18),

                  _buildLabel('Nominal Pembayaran'),

                  const SizedBox(height: 8),

                  TextFormField(
                    controller: _nominalController,
                    enabled: !_isLoading,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      RupiahInputFormatter(),
                    ],
                    decoration: _inputDecoration(
                      hintText: 'Masukkan nominal pembayaran',
                      prefixIcon: Icons.account_balance_wallet_rounded,
                      prefixText: 'Rp ',
                    ),
                    validator: (value) {
                      final String nominal =
                          value?.replaceAll(RegExp(r'[^0-9]'), '') ?? '';

                      if (nominal.isEmpty) {
                        return 'Nominal pembayaran wajib diisi.';
                      }

                      final int nilai = int.tryParse(nominal) ?? 0;

                      if (nilai <= 0) {
                        return 'Nominal pembayaran harus lebih dari 0.';
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: 18),

                  _buildLabel('Keterangan'),

                  const SizedBox(height: 8),

                  TextFormField(
                    controller: _keteranganController,
                    enabled: !_isLoading,
                    minLines: 3,
                    maxLines: 5,
                    decoration: _inputDecoration(
                      hintText: 'Masukkan keterangan',
                      prefixIcon: Icons.notes_rounded,
                    ).copyWith(alignLabelWithHint: true),
                  ),

                  const SizedBox(height: 28),

                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _isLoading ? null : _batal,
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(50),
                            foregroundColor: const Color(0xFF4B5563),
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
                          onPressed: _isLoading ? null : _simpanPembayaran,
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size.fromHeight(50),
                            backgroundColor: const Color(0xFF2563EB),
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: const Color(0xFF93C5FD),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.save_rounded, size: 20),
                                    SizedBox(width: 8),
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

  InputDecoration _inputDecoration({
    required String hintText,
    required IconData prefixIcon,
    IconData? suffixIcon,
    String? prefixText,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(color: Color(0xFF9CA3AF)),
      prefixIcon: Icon(prefixIcon, color: const Color(0xFF6B7280)),
      suffixIcon: suffixIcon == null
          ? null
          : Icon(suffixIcon, color: const Color(0xFF6B7280)),
      prefixText: prefixText,
      prefixStyle: const TextStyle(
        color: Color(0xFF111827),
        fontWeight: FontWeight.w600,
      ),
      filled: true,
      fillColor: const Color(0xFFF9FAFB),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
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
        borderSide: const BorderSide(color: Color(0xFF2563EB), width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFEF4444)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFEF4444), width: 1.5),
      ),
    );
  }
}

class RupiahInputFormatter extends TextInputFormatter {
  final NumberFormat _formatter = NumberFormat.decimalPattern('id_ID');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final String angka = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');

    if (angka.isEmpty) {
      return const TextEditingValue();
    }

    final int value = int.tryParse(angka) ?? 0;
    final String hasil = _formatter.format(value);

    return TextEditingValue(
      text: hasil,
      selection: TextSelection.collapsed(offset: hasil.length),
    );
  }
}
