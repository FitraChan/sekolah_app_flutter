import 'package:flutter/material.dart';
import 'package:sekolah_app/pembayaran/bayarTagihan.dart';
import 'package:sekolah_app/pembayaran/pembayaran.dart';

// Sesuaikan import halaman berikut dengan struktur project Anda.
// import 'history_bayar.dart';
// import 'bayar_tagihan.dart';

class MenuBayar extends StatelessWidget {
  const MenuBayar({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text(
          'Pembayaran',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF111827),
        elevation: 0,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Menu Pembayaran',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF111827),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Pilih menu pembayaran yang ingin Anda buka.',
                style: TextStyle(fontSize: 14, color: Color(0xFF6B7280)),
              ),
              const SizedBox(height: 24),

              Row(
                children: [
                  Expanded(
                    child: _paymentMenuCard(
                      context: context,
                      title: 'History Bayar',
                      subtitle: 'Lihat riwayat pembayaran siswa',
                      icon: Icons.history_rounded,
                      color: const Color(0xFF3B82F6),
                      onTap: () {
                        // Aktifkan setelah halaman HistoryBayar dibuat.

                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const PembayaranPage(),
                          ),
                        );

                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Halaman history pembayaran belum dibuat.',
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _paymentMenuCard(
                      context: context,
                      title: 'Bayar Tagihan',
                      subtitle: 'Lihat dan bayar tagihan siswa',
                      icon: Icons.payments_rounded,
                      color: const Color(0xFF10B981),
                      onTap: () {
                        // Aktifkan setelah halaman BayarTagihan dibuat.

                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const BayarTagihan(),
                          ),
                        );

                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Halaman bayar tagihan belum dibuat.',
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _paymentMenuCard({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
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
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: color, size: 28),
              ),

              const SizedBox(height: 24),

              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF111827),
                ),
              ),

              const SizedBox(height: 6),

              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: Color(0xFF6B7280),
                ),
              ),

              const SizedBox(height: 16),

              Row(
                children: [
                  Text(
                    'Buka menu',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                  const Spacer(),
                  Icon(Icons.arrow_forward_rounded, color: color, size: 20),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
