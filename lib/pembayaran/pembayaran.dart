import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:sekolah_app/pembayaran/pembayaranModel.dart';
import 'package:sekolah_app/pembayaran/pembayaranService.dart';

class PembayaranPage extends StatefulWidget {
  const PembayaranPage({super.key});

  @override
  State<PembayaranPage> createState() => _PembayaranPageState();
}

class _PembayaranPageState extends State<PembayaranPage> {
  final PembayaranService _service = PembayaranService();

  late Future<PembayaranResponse> _futurePembayaran;

  final NumberFormat _rupiah = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  @override
  void initState() {
    super.initState();
    _loadPembayaran();
  }

  void _loadPembayaran() {
    _futurePembayaran = _service.getPembayaranSiswa();
  }

  Future<void> _refresh() async {
    setState(() {
      _loadPembayaran();
    });

    await _futurePembayaran;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('Pembayaran Siswa'),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF111827),
        elevation: 0,
      ),
      body: FutureBuilder<PembayaranResponse>(
        future: _futurePembayaran,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return _errorWidget(snapshot.error.toString());
          }

          final data = snapshot.data;

          if (data == null) {
            return _errorWidget('Data pembayaran tidak ditemukan.');
          }

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text(
                  'LAPORAN CALON KEWAJIBAN SISWA',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF111827),
                  ),
                ),
                const SizedBox(height: 20),
                _buildSiswaCard(data.siswa),
                const SizedBox(height: 16),
                _buildPembayaranList(data.pembayaran),
                const SizedBox(height: 16),
                _buildTotalCard(data.pembayaran),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSiswaCard(SiswaPembayaran siswa) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildProfileRow(label: 'NIPD', value: siswa.nipd),
          const Divider(height: 24),
          _buildProfileRow(label: 'Nama Siswa', value: siswa.namaLengkap),
          const Divider(height: 24),
          _buildProfileRow(label: 'Kelas', value: siswa.kelas),
          const Divider(height: 24),
          _buildProfileRow(label: 'Jurusan', value: siswa.jurusan),
          const Divider(height: 24),
          _buildProfileRow(label: 'Angkatan', value: siswa.thnAjaran),
        ],
      ),
    );
  }

  Widget _buildProfileRow({required String label, required String value}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 105,
          child: Text(label, style: const TextStyle(color: Color(0xFF6B7280))),
        ),
        const Text(': '),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: Color(0xFF111827),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPembayaranList(List<ItemPembayaran> pembayaran) {
    if (pembayaran.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Column(
          children: [
            Icon(
              Icons.receipt_long_outlined,
              size: 48,
              color: Color(0xFF9CA3AF),
            ),
            SizedBox(height: 12),
            Text(
              'Belum ada data pembayaran.',
              style: TextStyle(color: Color(0xFF6B7280)),
            ),
          ],
        ),
      );
    }

    return Column(
      children: List.generate(pembayaran.length, (index) {
        final item = pembayaran[index];

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _buildPembayaranCard(nomor: index + 1, item: item),
        );
      }),
    );
  }

  Widget _buildPembayaranCard({
    required int nomor,
    required ItemPembayaran item,
  }) {
    final bool lunas = item.sisa <= 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$nomor',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2563EB),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  item.namaItem,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF111827),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: lunas
                      ? const Color(0xFFDCFCE7)
                      : const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  lunas ? 'Lunas' : 'Belum Lunas',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: lunas
                        ? const Color(0xFF15803D)
                        : const Color(0xFFB45309),
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 28),
          _buildNominalRow(label: 'Kewajiban', value: item.kewajiban),
          const SizedBox(height: 10),
          _buildNominalRow(label: 'Potongan', value: item.potongan),
          const SizedBox(height: 10),
          _buildNominalRow(label: 'Dibayar', value: item.dibayar),
          const SizedBox(height: 10),
          _buildNominalRow(
            label: 'Sisa',
            value: item.sisa,
            isBold: true,
            valueColor: item.sisa > 0
                ? const Color(0xFFDC2626)
                : const Color(0xFF16A34A),
          ),
        ],
      ),
    );
  }

  Widget _buildNominalRow({
    required String label,
    required double value,
    bool isBold = false,
    Color? valueColor,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: const Color(0xFF6B7280),
              fontWeight: isBold ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ),
        Text(
          _rupiah.format(value),
          style: TextStyle(
            fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
            color: valueColor ?? const Color(0xFF111827),
          ),
        ),
      ],
    );
  }

  Widget _buildTotalCard(List<ItemPembayaran> pembayaran) {
    final totalKewajiban = pembayaran.fold<double>(
      0,
      (total, item) => total + item.kewajiban,
    );

    final totalPotongan = pembayaran.fold<double>(
      0,
      (total, item) => total + item.potongan,
    );

    final totalDibayar = pembayaran.fold<double>(
      0,
      (total, item) => total + item.dibayar,
    );

    final totalSisa = totalKewajiban - totalPotongan - totalDibayar;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2563EB), Color(0xFF1D4ED8)],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          const Row(
            children: [
              Icon(Icons.calculate_rounded, color: Colors.white),
              SizedBox(width: 10),
              Text(
                'Total Pembayaran',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const Divider(height: 28, color: Colors.white24),
          _buildTotalRow(label: 'Total Kewajiban', value: totalKewajiban),
          const SizedBox(height: 10),
          _buildTotalRow(label: 'Total Potongan', value: totalPotongan),
          const SizedBox(height: 10),
          _buildTotalRow(label: 'Total Dibayar', value: totalDibayar),
          const Divider(height: 28, color: Colors.white24),
          _buildTotalRow(label: 'Total Sisa', value: totalSisa, isBold: true),
        ],
      ),
    );
  }

  Widget _buildTotalRow({
    required String label,
    required double value,
    bool isBold = false,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
        Text(
          _rupiah.format(value),
          style: TextStyle(
            color: Colors.white,
            fontSize: isBold ? 17 : 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _errorWidget(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 56,
              color: Color(0xFFEF4444),
            ),
            const SizedBox(height: 16),
            const Text(
              'Gagal memuat pembayaran',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              message.replaceFirst('Exception: ', ''),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF6B7280)),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () {
                setState(() {
                  _loadPembayaran();
                });
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }
}
