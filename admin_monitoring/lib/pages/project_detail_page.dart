import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class ProjectDetailPage extends StatelessWidget {
  const ProjectDetailPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF1A1A1A)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Detail Proyek',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF1A1A1A),
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.more_horiz, color: Color(0xFF1A1A1A)),
            onPressed: () {},
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Project Header Section
            Container(
              color: Colors.white,
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          image: const DecorationImage(
                            image: NetworkImage('https://images.unsplash.com/photo-1486406146926-c627a92ad1ab?q=80&w=2070&auto=format&fit=crop'),
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Alpha Headquarters',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF1A1A1A),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Icon(Icons.location_on, size: 16, color: Colors.grey[400]),
                                const SizedBox(width: 4),
                                Text(
                                  'San Francisco, CA',
                                  style: TextStyle(color: Colors.grey[500], fontSize: 14),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF00C853).withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Text(
                                    'Sesuai Jadwal',
                                    style: TextStyle(
                                      color: Color(0xFF00C853),
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '•  Selesai 24 Okt 2024',
                                  style: TextStyle(color: Colors.grey[500], fontSize: 12),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),
                  // Summary Cards
                  Row(
                    children: [
                      Expanded(
                        child: _buildSummaryCard(
                          context,
                          title: 'PENYELESAIAN',
                          icon: Icons.track_changes,
                          value: '78%',
                          subValue: '+4% minggu ini',
                          subValueColor: const Color(0xFF00C853),
                          progress: 0.78,
                          progressColor: const Color(0xFF1E51E5),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildSummaryCard(
                          context,
                          title: 'ANGGARAN',
                          icon: Icons.attach_money,
                          value: '\$2.4M',
                          subValue: 'Terpakai',
                          footer: 'Dari Total \$3.2M',
                          progress: null,
                          iconColor: const Color(0xFF1E51E5),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            // Financial Overview
            _buildSectionHeader('Ikhtisar Keuangan', onDetail: () {}),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 24),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.grey.withOpacity(0.1)),
              ),
              child: Column(
                children: [
                  SizedBox(
                    height: 150,
                    width: double.infinity,
                    child: CustomPaint(
                      painter: FinancialChartPainter(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildChartLegend('Aktual', const Color(0xFF1E51E5)),
                      const SizedBox(width: 24),
                      _buildChartLegend('Proyeksi', const Color(0xFFCFD8DC)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            // Location Gallery
            _buildSectionHeader('Galeri Lokasi', actionLabel: 'Lihat Semua', onDetail: () {}),
            SizedBox(
              height: 180,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 24),
                children: [
                  _buildGalleryItem(
                    'Fondasi',
                    '2 jam yang lalu',
                    'https://images.unsplash.com/photo-1541888946425-d81bb19480c5?q=80&w=2070&auto=format&fit=crop',
                  ),
                  const SizedBox(width: 16),
                  _buildGalleryItem(
                    'Ekskavasi',
                    'Kemarin',
                    'https://images.unsplash.com/photo-1504307651254-35680f356dfd?q=80&w=2070&auto=format&fit=crop',
                  ),
                  const SizedBox(width: 16),
                  _buildGalleryItem(
                    'Perencanaan',
                    '2 hari lalu',
                    'https://images.unsplash.com/photo-1503387762-592f25a94025?q=80&w=2070&auto=format&fit=crop',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            // Upcoming Tasks
            _buildSectionHeader('Tugas Mendatang'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  _buildTaskItem(
                    'Tinjau cetak biru struktural',
                    'Ditugaskan ke: Tim Engineering',
                    true,
                    statusLabel: 'Selesai',
                  ),
                  const SizedBox(height: 12),
                  _buildTaskItem(
                    'Pengecekan inspeksi keselamatan',
                    'Batas: Hari Ini, 14:00',
                    false,
                    avatarUrl: 'https://i.pravatar.cc/150?u=a042581f4e29026704d',
                  ),
                  const SizedBox(height: 12),
                  _buildTaskItem(
                    'Konfirmasi pengiriman material',
                    'Batas: Besok',
                    false,
                    priorityLabel: 'Tinggi',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            // Recent Activity
            _buildSectionHeader('Aktivitas Terbaru'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  _buildActivityTimelineItem(
                    'Rencana Proyek Diperbarui',
                    'Sarah Jenkins mengunggah "v2.4_Structural_Final.pdf"',
                    '10:42 AM',
                    isFirst: true,
                    isActive: true,
                  ),
                  _buildActivityTimelineItem(
                    'Persetujuan Anggaran',
                    'Anggaran material Q3 disetujui oleh Dep. Keuangan.',
                    'Kemarin, 18:15',
                  ),
                  _buildActivityTimelineItem(
                    'Anggota Tim Baru',
                    'David Chen bergabung ke grup "Site Safety".',
                    '12 Okt 2024',
                    isLast: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 48),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, {String? actionLabel, VoidCallback? onDetail}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF1A1A1A),
            ),
          ),
          if (onDetail != null)
            TextButton(
              onPressed: onDetail,
              child: Text(
                actionLabel ?? 'Detail',
                style: const TextStyle(color: Color(0xFF1E51E5), fontWeight: FontWeight.bold),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(
    BuildContext context, {
    required String title,
    required IconData icon,
    required String value,
    required String subValue,
    Color? subValueColor,
    String? footer,
    double? progress,
    Color? progressColor,
    Color? iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: TextStyle(color: Colors.grey[500], fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.8)),
              Icon(icon, size: 18, color: iconColor ?? Colors.grey[400]),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              const SizedBox(width: 8),
              if (progress != null)
                Expanded(
                  child: Text(
                    subValue,
                    style: TextStyle(color: subValueColor, fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                ),
            ],
          ),
          if (progress == null)
            Text(subValue, style: TextStyle(color: Colors.grey[400], fontSize: 12)),
          const SizedBox(height: 12),
          if (progress != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                backgroundColor: const Color(0xFFF1F4F9),
                color: progressColor,
                minHeight: 6,
              ),
            )
          else if (footer != null)
            Text(footer, style: TextStyle(color: Colors.grey[500], fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildChartLegend(String label, Color color) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
      ],
    );
  }

  Widget _buildGalleryItem(String title, String subtitle, String imageUrl) {
    return Container(
      width: 140,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        image: DecorationImage(
          image: NetworkImage(imageUrl),
          fit: BoxFit.cover,
          colorFilter: ColorFilter.mode(Colors.black.withOpacity(0.3), BlendMode.darken),
        ),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
          Text(subtitle, style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 11)),
        ],
      ),
    );
  }

  Widget _buildTaskItem(String title, String subtitle, bool isCompleted, {String? statusLabel, String? priorityLabel, String? avatarUrl}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.withOpacity(0.1)),
      ),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: isCompleted ? const Color(0xFF1E51E5) : Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: isCompleted ? const Color(0xFF1E51E5) : Colors.grey[300]!, width: 2),
            ),
            child: isCompleted ? const Icon(Icons.check, size: 14, color: Colors.white) : null,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    decoration: isCompleted ? TextDecoration.lineThrough : null,
                    color: isCompleted ? Colors.grey[400] : const Color(0xFF1A1A1A),
                  ),
                ),
                Text(subtitle, style: TextStyle(color: Colors.grey[500], fontSize: 12)),
              ],
            ),
          ),
          if (statusLabel != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(8)),
              child: Text(statusLabel, style: TextStyle(color: Colors.grey[600], fontSize: 11, fontWeight: FontWeight.bold)),
            ),
          if (priorityLabel != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(color: const Color(0xFFFF5252).withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
              child: const Text('Tinggi', style: TextStyle(color: Color(0xFFFF5252), fontSize: 11, fontWeight: FontWeight.bold)),
            ),
          if (avatarUrl != null)
            CircleAvatar(radius: 12, backgroundImage: NetworkImage(avatarUrl)),
        ],
      ),
    );
  }

  Widget _buildActivityTimelineItem(String title, String subtitle, String time, {bool isFirst = false, bool isLast = false, bool isActive = false}) {
    return IntrinsicHeight(
      child: Row(
        children: [
          Column(
            children: [
              Container(
                width: 2,
                height: 16,
                color: isFirst ? Colors.transparent : Colors.grey[200],
              ),
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: isActive ? const Color(0xFF1E51E5) : Colors.grey[300],
                  shape: BoxShape.circle,
                ),
              ),
              Expanded(
                child: Container(
                  width: 2,
                  color: isLast ? Colors.transparent : Colors.grey[200],
                ),
              ),
            ],
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 4),
                  Text(subtitle, style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                  const SizedBox(height: 4),
                  Text(time, style: TextStyle(color: Colors.grey[400], fontSize: 12)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class FinancialChartPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Drawn to match the mock-up look
    final actualPaint = Paint()
      ..color = const Color(0xFF1E51E5)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;

    final projectionPaint = Paint()
      ..color = const Color(0xFFCFD8DC)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    // Actual Line
    final actualPath = Path();
    actualPath.moveTo(0, size.height * 0.8);
    actualPath.lineTo(size.width * 0.3, size.height * 0.6);
    actualPath.lineTo(size.width * 0.6, size.height * 0.7);
    actualPath.lineTo(size.width * 0.8, size.height * 0.4);

    // Projection Line
    final projectionPath = Path();
    projectionPath.moveTo(size.width * 0.8, size.height * 0.4);
    projectionPath.lineTo(size.width, size.height * 0.3);

    canvas.drawPath(actualPath, actualPaint);
    canvas.drawPath(projectionPath, projectionPaint);

    // Points
    final dotPaint = Paint()..color = const Color(0xFF1E51E5);
    final innerDotPaint = Paint()..color = Colors.white;

    canvas.drawCircle(Offset(size.width * 0.8, size.height * 0.4), 6, dotPaint);
    canvas.drawCircle(Offset(size.width * 0.8, size.height * 0.4), 3, innerDotPaint);

    // X-Axis labels
    const labels = ['Jan', 'Feb', 'Mar', 'Apr'];
    final textPainter = TextPainter(textDirection: TextDirection.ltr);

    for (int i = 0; i < labels.length; i++) {
      textPainter.text = TextSpan(
        text: labels[i],
        style: TextStyle(color: Colors.grey[400], fontSize: 12),
      );
      textPainter.layout();
      textPainter.paint(canvas, Offset(size.width * 0.1 + (i * size.width * 0.25), size.height + 10));
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
