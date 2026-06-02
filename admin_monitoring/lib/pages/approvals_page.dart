import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class ApprovalsPage extends StatelessWidget {
  const ApprovalsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8F9FB),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Color(0xFF1A1A1A)),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            'Persetujuan',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF1A1A1A),
            ),
          ),
          centerTitle: true,
          actions: [
            IconButton(
              icon: const Icon(Icons.search, color: Color(0xFF1A1A1A)),
              onPressed: () {},
            ),
            const SizedBox(width: 8),
          ],
          bottom: TabBar(
            indicatorColor: const Color(0xFF1E51E5),
            indicatorWeight: 3,
            labelColor: const Color(0xFF1E51E5),
            unselectedLabelColor: Colors.grey[500],
            labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            tabs: const [
              Tab(text: 'Menunggu (4)'),
              Tab(text: 'Riwayat'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildWaitingTab(context),
            const Center(child: Text('Riwayat Persetujuan Kosong')),
          ],
        ),
      ),
    );
  }

  Widget _buildWaitingTab(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'PERLU TINDAKAN',
                style: TextStyle(
                  color: Colors.grey[500],
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
              TextButton(
                onPressed: () {},
                child: const Text(
                  'Pilih Semua',
                  style: TextStyle(color: Color(0xFF1E51E5), fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Visit Report Card
          _buildApprovalCard(
            context,
            type: 'report',
            title: 'Laporan Kunjungan ...',
            subtitle: 'Diajukan oleh John Doe • 2 jam lalu',
            description: 'Pemeriksaan pengecoran pondasi diperlukan. Verifikasi campuran beto...',
            priority: 'Mendesak',
            priorityColor: const Color(0xFFFFF3E0),
            priorityTextColor: Colors.orange[800]!,
            icon: Icons.description_outlined,
            iconBg: const Color(0xFFE3F2FD),
            iconColor: const Color(0xFF1E51E5),
          ),
          const SizedBox(height: 16),
          // Budget Card
          _buildApprovalCard(
            context,
            type: 'budget',
            title: 'Pengajuan Anggaran: ...',
            subtitle: 'Diajukan oleh Sarah Smith • 4 jam lalu',
            priority: 'Sedang',
            priorityColor: const Color(0xFFF1F4F9),
            priorityTextColor: Colors.blueGrey[600]!,
            icon: Icons.attach_money_rounded,
            iconBg: const Color(0xFFF3E5F5),
            iconColor: Colors.purple[400]!,
            amount: 'Rp 12.500.000',
            oldAmount: 'Rp 10.000.000',
          ),
          const SizedBox(height: 16),
          // Timeline Card
          _buildApprovalCard(
            context,
            type: 'timeline',
            title: 'Perpanjangan Timeline',
            subtitle: 'Diajukan oleh Mike Ross • 5 jam lalu',
            priority: 'Tinggi',
            priorityColor: const Color(0xFFFFF3E0).withOpacity(0.5),
            priorityTextColor: Colors.orange[800]!,
            icon: Icons.calendar_today_outlined,
            iconBg: const Color(0xFFFFF3E0),
            iconColor: Colors.orange[800]!,
            oldDate: '24 Okt',
            newDate: '02 Nov',
          ),
          const SizedBox(height: 16),
          // User Access Card
          _buildApprovalCard(
            context,
            type: 'access',
            title: 'Akses Pengguna: Logi...',
            subtitle: 'Diajukan oleh Admin • 1 hari lalu',
            description: 'Pemberian akses untuk modul gudang sedang menunggu.',
            footerText: 'Memerlukan persetujuan admin senior',
            priority: 'Rendah',
            priorityColor: const Color(0xFFF1F4F9),
            priorityTextColor: Colors.grey[600]!,
            icon: Icons.person_add_outlined,
            iconBg: const Color(0xFFE0F2F1),
            iconColor: const Color(0xFF00BFA5),
          ),
          const SizedBox(height: 48),
        ],
      ),
    );
  }

  Widget _buildApprovalCard(
    BuildContext context, {
    required String type,
    required String title,
    required String subtitle,
    String? description,
    required String priority,
    required Color priorityColor,
    required Color priorityTextColor,
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    String? amount,
    String? oldAmount,
    String? oldDate,
    String? newDate,
    String? footerText,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.withOpacity(0.1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(14)),
                      child: Icon(icon, color: iconColor),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(color: priorityColor, borderRadius: BorderRadius.circular(8)),
                                child: Text(
                                  priority,
                                  style: TextStyle(color: priorityTextColor, fontSize: 11, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(subtitle, style: TextStyle(color: Colors.grey[500], fontSize: 12)),
                        ],
                      ),
                    ),
                  ],
                ),
                if (description != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    description,
                    style: TextStyle(color: Colors.blueGrey[800], fontSize: 14, height: 1.5),
                  ),
                ],
                if (type == 'budget') ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Text(amount!, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      const SizedBox(width: 8),
                      Text(
                        oldAmount!,
                        style: TextStyle(color: Colors.grey[400], fontSize: 12, decoration: TextDecoration.lineThrough),
                      ),
                    ],
                  ),
                ],
                if (type == 'timeline') ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: const Color(0xFFF8F9FB), borderRadius: BorderRadius.circular(12)),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('Saat ini: $oldDate', style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                        const SizedBox(width: 16),
                        Icon(Icons.arrow_forward_rounded, size: 14, color: Colors.grey[400]),
                        const SizedBox(width: 16),
                        Text('Baru: $newDate', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      ],
                    ),
                  ),
                ],
                if (footerText != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    footerText,
                    style: TextStyle(color: Colors.grey[400], fontSize: 12, fontStyle: FontStyle.italic),
                  ),
                ],
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                if (type == 'budget') ...[
                  Expanded(
                    child: TextButton(
                      onPressed: () {},
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        backgroundColor: const Color(0xFFF1F4F9),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Detail', style: TextStyle(color: Color(0xFF1A1A1A), fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {},
                      style: ElevatedButton.styleFrom(
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        backgroundColor: const Color(0xFF10B981),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Setujui', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ] else ...[
                  Expanded(
                    child: TextButton(
                      onPressed: () {},
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        backgroundColor: const Color(0xFFFFEBEE),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.close_rounded, size: 18, color: Colors.red[400]),
                          const SizedBox(width: 8),
                          Text('Tolak', style: TextStyle(color: Colors.red[400], fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextButton(
                      onPressed: () {},
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        backgroundColor: const Color(0xFFE8F5E9),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.check_rounded, size: 18, color: Colors.green[600]),
                          const SizedBox(width: 8),
                          Text('Setujui', style: TextStyle(color: Colors.green[600], fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
