import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'project_detail_page.dart';
import 'team_monitoring_page.dart';
import 'reports_export_page.dart';

class AllProjectsPage extends StatelessWidget {
  const AllProjectsPage({super.key});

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
          'Semua Proyek',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF1A1A1A),
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.more_vert, color: Color(0xFF1A1A1A)),
            onPressed: () {},
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
            child: Column(
              children: [
                // Search Bar
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F4F9),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'Cari nama, ID atau lokasi',
                      hintStyle: TextStyle(color: Colors.grey[500], fontSize: 14),
                      icon: Icon(Icons.search, color: Colors.grey[500]),
                      border: InputBorder.none,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                // Filter Chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildFilterChip('Status', true),
                      const SizedBox(width: 10),
                      _buildFilterChip('Prioritas', false),
                      const SizedBox(width: 10),
                      _buildFilterChip('Lokasi', false),
                      const SizedBox(width: 10),
                      _buildFilterChip('Manajer', false),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _buildProjectCard(
                  context,
                  title: 'Downtown Office Tower',
                  location: 'Jakarta Pusat',
                  status: 'Tepat Waktu',
                  statusColor: const Color(0xFF00C853),
                  deadline: '15 Des 2024',
                  progress: 0.75,
                  imageColor: Colors.blue[800]!,
                ),
                const SizedBox(height: 16),
                _buildProjectCard(
                  context,
                  title: 'Logistics Hub Phase 2',
                  location: 'Surabaya, Jawa Timur',
                  status: 'Peringatan',
                  statusColor: const Color(0xFFFFAB40),
                  deadline: '30 Nov 2024',
                  progress: 0.45,
                  imageColor: Colors.brown[600]!,
                ),
                const SizedBox(height: 16),
                _buildProjectCard(
                  context,
                  title: 'Riverfront Apartments',
                  location: 'Medan, Sumut',
                  status: 'Terlambat',
                  statusColor: const Color(0xFFFF5252),
                  deadline: 'Terlewat: 10 Okt 2024',
                  deadlineColor: const Color(0xFFFF5252),
                  progress: 0.92,
                  imageColor: Colors.blueGrey[700]!,
                ),
                const SizedBox(height: 16),
                _buildProjectCard(
                  context,
                  title: 'Tech Park Renovation',
                  location: 'Bandung, Jawa Barat',
                  status: 'Tepat Waktu',
                  statusColor: const Color(0xFF00C853),
                  deadline: '20 Jan 2025',
                  progress: 0.15,
                  imageColor: Colors.grey[800]!,
                ),
                const SizedBox(height: 16),
                _buildProjectCard(
                  context,
                  title: 'City Bridge Repair',
                  location: 'Makassar, Sulsel',
                  status: 'Peringatan',
                  statusColor: const Color(0xFFFFAB40),
                  deadline: '14 Feb 2025',
                  progress: 0.30,
                  imageColor: Colors.cyan[800]!,
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomNav(context),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: FloatingActionButton(
        onPressed: () {},
        backgroundColor: const Color(0xFF1E51E5),
        elevation: 8,
        shape: const CircleBorder(),
        child: const Icon(Icons.add, color: Colors.white, size: 32),
      ),
    );
  }

  Widget _buildFilterChip(String label, bool isSelected) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: isSelected ? const Color(0xFF1E51E5) : const Color(0xFF1A1A1A),
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          const SizedBox(width: 4),
          Icon(Icons.keyboard_arrow_down, size: 18, color: Colors.grey[600]),
        ],
      ),
    );
  }

  Widget _buildProjectCard(
    BuildContext context, {
    required String title,
    required String location,
    required String status,
    required Color statusColor,
    required String deadline,
    required double progress,
    required Color imageColor,
    Color? deadlineColor,
  }) {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const ProjectDetailPage()),
        );
      },
      child: Container(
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: imageColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.business, color: Colors.white70),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.location_on, size: 14, color: Colors.grey[400]),
                          const SizedBox(width: 4),
                          Text(location, style: TextStyle(color: Colors.grey[500], fontSize: 13)),
                        ],
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    status,
                    style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  deadline.startsWith('Terlewat') ? deadline : 'Tenggat: $deadline',
                  style: TextStyle(
                    color: deadlineColor ?? Colors.grey[500],
                    fontSize: 12,
                    fontWeight: deadlineColor != null ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
                Text(
                  '${(progress * 100).toInt()}%',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                backgroundColor: const Color(0xFFF1F4F9),
                color: statusColor,
                minHeight: 8,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNav(BuildContext context) {
    return BottomAppBar(
      height: 80,
      color: Colors.white,
      shape: const CircularNotchedRectangle(),
      notchMargin: 10,
      elevation: 20,
      clipBehavior: Clip.antiAlias,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                _navItem(Icons.grid_view_rounded, 'Dashboard', false, onTap: () => Navigator.pop(context)),
                const SizedBox(width: 20),
                _navItem(Icons.folder_rounded, 'Proyek', true),
              ],
            ),
            Row(
              children: [
                _navItem(Icons.people_rounded, 'Tim', false, onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const TeamMonitoringPage()),
                  );
                }),
                const SizedBox(width: 20),
                _navItem(Icons.bar_chart_rounded, 'Laporan', false, onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const ReportsExportPage()),
                  );
                }),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _navItem(IconData icon, String label, bool isActive, {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 70,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: isActive ? const Color(0xFF1E51E5) : Colors.grey[400],
              size: 24,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: isActive ? const Color(0xFF1E51E5) : Colors.grey[400],
                fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
              ),
            ),
            if (isActive)
              Container(
                margin: const EdgeInsets.only(top: 4),
                width: 4,
                height: 4,
                decoration: const BoxDecoration(
                  color: Color(0xFF1E51E5),
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
