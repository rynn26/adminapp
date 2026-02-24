import 'package:flutter/material.dart';
import 'dart:async';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import '../models/document_category.dart';
import 'sub_category_page.dart';
import '../services/system/export_service.dart';
import 'package:adminapp/services/remote/supabase_service.dart';
import 'package:adminapp/services/system/notification_service.dart';
import 'package:adminapp/services/ml/mock_ml_service.dart';
import 'package:adminapp/services/ml/ml_model_service.dart';
import 'package:adminapp/core/monitoring/metrics_service.dart';

import 'pending_review_page.dart';
import 'document_review_page.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  late Future<Map<String, dynamic>> _dashboardDataFuture;


  @override
  void initState() {
    super.initState();
    _dashboardDataFuture = _loadDashboardData();

  }

  @override
  void dispose() {

    super.dispose();
  }

  Future<Map<String, dynamic>> _loadDashboardData() async {
    // Check and update expired documents
    int updatedCount = await SupabaseService.checkAndUpdateExpiredDocuments();
    if (updatedCount > 0) {
      // Small artificial delay to allow DB consistency if needed (usually optional but safer)
      await Future.delayed(const Duration(milliseconds: 500));
    }

    final expiring = await SupabaseService.getExpiringDocuments();
    
    // Check and show system notifications
    await NotificationService.checkForExpiringDocuments(expiring);

    final results = await Future.wait([
      SupabaseService.getCategories(),
      SupabaseService.getRecentDocuments(limit: 5),
      SupabaseService.getPendingCount(),
      Future.value(expiring), // Use the already fetched expiring documents
      if (SupabaseService.currentUserProfile == null) SupabaseService.getCurrentProfile() else Future.value(null),
      SupabaseService.getMonthlyDocumentCounts(),
      SupabaseService.getTopUploaders(),
      SupabaseService.getAllProfiles(),
    ]);
    return {
      'categories': results[0] as List<MainCategory>,
      'recentDocs': results[1] as List<DocumentItem>,
      'pendingCount': results[2] as int,
      'expiringDocs': results[3] as List<DocumentItem>,
      'monthlyCounts': results[5] as Map<String, int>,
      'topUploaders': results[6] as List<Map<String, dynamic>>,
      'profiles': results[7] as List<AppProfile>,
    };
  }

  void _refresh() {
    setState(() {
      _dashboardDataFuture = _loadDashboardData();
    });
  }

  @override
  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _dashboardDataFuture,
      builder: (context, snapshot) {
        final isLoading = snapshot.connectionState == ConnectionState.waiting;
        final data = snapshot.data;
        final expiringDocs = data != null ? (data['expiringDocs'] as List<DocumentItem>) : <DocumentItem>[];
        final pendingCount = data != null ? (data['pendingCount'] as int) : 0;

        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: AppBar(
            backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
            elevation: 0,
            title: const Text(
              "Dashboard",
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
            centerTitle: true,
            actions: [
              // Test Notification Button
              IconButton(
                icon: const Icon(Icons.bug_report, color: Colors.white70),
                tooltip: "Tes Notifikasi",
                onPressed: () async {
                  await NotificationService.showNotification(
                    id: 999,
                    title: "Tes Notifikasi Berhasil!",
                    body: "Ini adalah contoh notifikasi sistem HP.",
                  );
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Mencoba mengirim notifikasi...")),
                    );
                  }
                },
              ),
              // ML Simulation Button
              IconButton(
                icon: const Icon(Icons.psychology, color: Colors.white70),
                tooltip: "Simulasi ML Ops",
                onPressed: () async {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Menjalankan simulasi ML Model...")),
                  );
                  try {
                    final result = await MockMLService().predictDocumentType([1, 2, 3]);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text("Prediksi Model: $result"),
                          backgroundColor: Colors.green,
                        ),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text("Prediksi Gagal: $e"),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  }
                },
              ),
              // Notification Bell with Badge
              Stack(
                alignment: Alignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.notifications, color: Colors.white),
                    onPressed: isLoading || expiringDocs.isEmpty 
                      ? () => _showNoNotifications(context) 
                      : () => _showExpiringSheet(expiringDocs),
                  ),
                  if (expiringDocs.isNotEmpty)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                        child: Text(
                          '${expiringDocs.length}',
                          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              ),
              IconButton(
                icon: const Icon(Icons.refresh, color: Colors.white),
                onPressed: _refresh,
              ),
            ],
          ),
          body: Builder(
            builder: (context) {
              if (isLoading) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline, size: 50, color: Colors.red),
                      const SizedBox(height: 12),
                      Text(
                        'Gagal memuat data:\n${snapshot.error}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.grey),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _refresh,
                        child: const Text('Coba Lagi'),
                      ),
                    ],
                  ),
                );
              }

              final categories = data!['categories'] as List<MainCategory>;
              final recentDocs = data['recentDocs'] as List<DocumentItem>;
              // pendingCount used above
              // expiringDocs used above
              final monthlyCounts = data['monthlyCounts'] as Map<String, int>;
              final topUploaders = data['topUploaders'] as List<Map<String, dynamic>>;
              final profiles = data['profiles'] as List<AppProfile>;
              final totalDocs = categories.fold<int>(0, (sum, c) => sum + c.totalDocuments);
              
              return _buildContent(categories, recentDocs, totalDocs, pendingCount, expiringDocs, monthlyCounts, topUploaders, profiles);
            },
          ),
        );
      },
    );
  }

  void _showNoNotifications(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Tidak ada notifikasi baru'), duration: Duration(seconds: 2)),
    );
  }

  void _showExpiringSheet(List<DocumentItem> docs) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.75,
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 20, offset: const Offset(0, -5))
          ],
        ),
        child: Column(
          children: [
            // Handle bar
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 12),
                width: 50,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(2.5),
                ),
              ),
            ),
            
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
              child: Row(
                children: [
                   Container(
                     padding: const EdgeInsets.all(12),
                     decoration: BoxDecoration(
                       gradient: const LinearGradient(colors: [Colors.redAccent, Colors.red]),
                       borderRadius: BorderRadius.circular(16),
                       boxShadow: [BoxShadow(color: Colors.red.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4))]
                     ),
                     child: const Icon(Icons.notifications_active_rounded, color: Colors.white, size: 24),
                   ),
                   const SizedBox(width: 16),
                   Expanded(
                     child: Column(
                       crossAxisAlignment: CrossAxisAlignment.start,
                       children: [
                         Text(
                           "Notifikasi Kadaluarsa", 
                           style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, letterSpacing: -0.5, color: Colors.grey.shade900)
                         ),
                         Text("${docs.length} dokumen membutuhkan perhatian", style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                       ],
                     ),
                   ),
                   IconButton(
                     icon: Container(
                       padding: const EdgeInsets.all(4),
                       decoration: BoxDecoration(color: Colors.grey.withOpacity(0.1), shape: BoxShape.circle),
                       child: const Icon(Icons.close, size: 20)
                     ),
                     onPressed: () => Navigator.pop(context)
                   ),
                ],
              ),
            ),
            
            const Divider(height: 1),

            // List
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.all(20),
                itemCount: docs.length,
                separatorBuilder: (_, __) => const SizedBox(height: 16),
                itemBuilder: (context, index) {
                  final doc = docs[index];
                  return Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))
                      ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
                           Navigator.pop(context);
                           Navigator.push(
                             context,
                             MaterialPageRoute(
                               builder: (context) => DocumentReviewPage(
                                 document: doc,
                                 categoryName: 'Kadaluarsa',
                                 subCategoryName: 'Monitoring',
                                 categoryColor: Colors.red,
                               ),
                             ),
                           );
                        },
                        borderRadius: BorderRadius.circular(20),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                               Container(
                                 width: 48,
                                 height: 48,
                                 decoration: BoxDecoration(
                                   color: Colors.red.withOpacity(0.08),
                                   borderRadius: BorderRadius.circular(12),
                                 ),
                                 child: const Icon(Icons.warning_amber_rounded, color: Colors.red, size: 26),
                               ),
                               const SizedBox(width: 16),
                               Expanded(
                                 child: Column(
                                   crossAxisAlignment: CrossAxisAlignment.start,
                                   children: [
                                     Text(
                                       doc.name, 
                                       style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, letterSpacing: -0.2)
                                     ),
                                     const SizedBox(height: 4),
                                     Row(
                                       children: [
                                         Icon(Icons.event_note_rounded, size: 14, color: Colors.grey.shade500),
                                         const SizedBox(width: 4),
                                         Text(
                                           "Kadaluarsa: ${doc.expiryDate ?? '-'}", 
                                           style: TextStyle(color: Colors.red.shade700, fontSize: 12, fontWeight: FontWeight.w600)
                                         ),
                                       ],
                                     ),
                                   ],
                                 ),
                               ),
                               Icon(Icons.chevron_right_rounded, color: Colors.grey.shade400),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(
      List<MainCategory> categories, 
      List<DocumentItem> recentDocs, 
      int totalDocs, 
      int pendingCount, 
      List<DocumentItem> expiringDocs,
      Map<String, int> monthlyCounts,
      List<Map<String, dynamic>> topUploaders,
      List<AppProfile> profiles,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 600;

        
        return SingleChildScrollView(
          padding: EdgeInsets.all(isNarrow ? 16 : 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Greeting header
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(isNarrow ? 20 : 28),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF2F5FD0), Color(0xFF4A7BEF)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(color: const Color(0xFF2F5FD0).withValues(alpha: 0.2), blurRadius: 10, offset: const Offset(0, 4))
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "PT Tejacipta Rekasarana",
                      style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    const Text("CV Karya Cipta Gemilang", style: TextStyle(color: Colors.white70, fontSize: 13)),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(20)),
                      child: const Text(
                        "Document Management System",
                        style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),
              const _SectionHeader(title: "Ringkasan Dokumen"),
              const SizedBox(height: 14),

                _buildStaggeredGrid(context, categories, pendingCount),

              const SizedBox(height: 16),
              const _SectionHeader(title: "Aksi Cepat"),
              const SizedBox(height: 14),

              // Horizontal Quick Actions
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      if (categories.isNotEmpty)
                        _buildQuickAction(Icons.folder_open, "Perencanaan", const Color(0xFF2F5FD0),
                            () => _navigateToCategory(context, categories, 0)),
                      const SizedBox(width: 16),
                      if (categories.length > 1)
                        _buildQuickAction(Icons.visibility, "Pengawasan", const Color(0xFF4CAF50),
                            () => _navigateToCategory(context, categories, 1)),
                      const SizedBox(width: 16),
                      if (categories.length > 2)
                        _buildQuickAction(Icons.admin_panel_settings, "Administrasi", const Color(0xFFFF9800),
                            () => _navigateToCategory(context, categories, 2)),
                      const SizedBox(width: 16),
                      if (categories.length > 3)
                        _buildQuickAction(Icons.business_center, "Profil", const Color(0xFF9C27B0),
                            () => _navigateToCategory(context, categories, 3)),
                    ],
                  ),
                ),
              ),

              if (expiringDocs.isNotEmpty) ...[
                const SizedBox(height: 28),
                const _SectionHeader(title: "Segera Kadaluarsa"),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    children: expiringDocs.map((doc) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          const Icon(Icons.warning_amber_rounded, color: Colors.red, size: 20),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(doc.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                Text("Exp: ${doc.expiryDate ?? '-'}", style: const TextStyle(color: Colors.red, fontSize: 11)),
                              ],
                            ),
                          ),
                          const Icon(Icons.arrow_forward_ios, size: 12, color: Colors.red),
                        ],
                      ),
                    )).toList(),
                  ),
                ),
              ],

              const SizedBox(height: 28),
              _buildModelInfoSection(),
              
              const SizedBox(height: 28),
              _buildStatsSection(categories, totalDocs),
              
              const SizedBox(height: 28),
              _buildAnalyticsSection(monthlyCounts, topUploaders, profiles),

              const SizedBox(height: 28),
              _buildRecentActivitiesSection(recentDocs),

              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.download),
                  label: const Text("Export Semua Dokumen (PDF)"),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () {
                    final allDocs = <DocumentItem>[];
                    for (final cat in categories) {
                      for (final sub in cat.subCategories) {
                        allDocs.addAll(sub.documents);
                      }
                    }
                    ExportService.exportToPdf(title: 'Semua Dokumen', subTitle: 'PT Tejacipta Rekasarana', documents: allDocs);
                  },
                ),
              ),
              const SizedBox(height: 60),
            ],
          ),
        );
      }
    );
  }

  Widget _buildPendingCard(BuildContext context, int count) {
    const color = Colors.orange;
    
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () async {
        final result = await Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const PendingReviewPage()),
        );
        if (result == true) _refresh();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.3), width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: color.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.rate_review_rounded, color: color, size: 20),
                ),
                const Spacer(),
                const Icon(Icons.arrow_forward_ios, color: color, size: 12),
              ],
            ),
            const SizedBox(height: 12),
            const Text("Review Diperlukan", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87)),
            Text("$count dokumen pending", style: const TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCard(BuildContext context, MainCategory category) {
    final color = Color(int.parse('FF${category.color}', radix: 16));
    final iconMap = {
      'engineering': Icons.engineering, 
      'visibility': Icons.visibility, 
      'admin_panel_settings': Icons.admin_panel_settings, 
      'business_center': Icons.business_center
    };

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => SubCategoryPage(category: category))),
      child: Container(
        padding: const EdgeInsets.all(10), // Even less padding
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 3))],
          border: Border.all(color: color.withValues(alpha: 0.1)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(iconMap[category.iconName] ?? Icons.folder, color: color, size: 20),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${category.totalDocuments}', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
                Text(
                  category.name.replaceFirst('Dokumen ', ''), 
                  style: const TextStyle(color: Colors.grey, fontSize: 9.5, fontWeight: FontWeight.w500), 
                  maxLines: 1, 
                  overflow: TextOverflow.ellipsis
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickAction(IconData icon, String label, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: SizedBox(
          width: 75,
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(12), 
                decoration: BoxDecoration(color: color.withValues(alpha: 0.15), shape: BoxShape.circle), 
                child: Icon(icon, color: color, size: 24)
              ),
              const SizedBox(height: 6),
              Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatsSection(List<MainCategory> categories, int totalDocs) {
    if (totalDocs == 0) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionHeader(title: "Distribusi Dokumen"),
          const SizedBox(height: 24),
          Row(
            children: [
              // Chart
              Expanded(
                flex: categories.length > 2 ? 1 : 2,
                child: SizedBox(
                  height: 160,
                  child: PieChart(
                    PieChartData(
                      sectionsSpace: 4,
                      centerSpaceRadius: 35,
                      sections: categories.map((cat) {
                        final color = Color(int.parse('FF${cat.color}', radix: 16));
                        final percentage = totalDocs > 0 ? (cat.totalDocuments / totalDocs) * 100 : 0;
                        return PieChartSectionData(
                          color: color,
                          value: cat.totalDocuments.toDouble(),
                          title: percentage > 10 ? '${percentage.toStringAsFixed(0)}%' : '',
                          radius: 45,
                          titleStyle: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              // Legend
              Expanded(
                flex: 1,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: categories.map((cat) {
                    final color = Color(int.parse('FF${cat.color}', radix: 16));
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: color,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              cat.name.replaceFirst('Dokumen ', ''),
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: Colors.black87,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Divider(height: 1),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildCompactStat("Sub-Kategori", "${categories.fold<int>(0, (sum, c) => sum + c.subCategories.length)}", const Color(0xFF4CAF50)),
              Container(width: 1, height: 20, color: Colors.grey.withValues(alpha: 0.2)),
              _buildCompactStat("Total Dokumen", "$totalDocs", const Color(0xFFFF9800)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRecentActivitiesSection(List<DocumentItem> recentDocs) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeader(title: "Riwayat Aktivitas"),
        const SizedBox(height: 14),
        Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: recentDocs.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(20),
                  child: Center(child: Text("Belum ada riwayat aktivitas", style: TextStyle(color: Colors.grey, fontSize: 13))),
                )
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: recentDocs.length,
                  separatorBuilder: (context, index) => Divider(height: 1, color: Colors.grey.shade100, indent: 16, endIndent: 16),
                  itemBuilder: (context, index) {
                    final doc = recentDocs[index];
                    IconData icon;
                    Color color;
                    switch (doc.type) {
                      case 'pdf': icon = Icons.picture_as_pdf; color = Colors.red; break;
                      case 'excel': icon = Icons.table_chart; color = Colors.green; break;
                      case 'image': icon = Icons.image; color = Colors.orange; break;
                      default: icon = Icons.description; color = Colors.blue;
                    }
                    return ListTile(
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                        child: Icon(icon, color: color, size: 20),
                      ),
                      title: Text(doc.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: Text("Berhasil di-upload • ${doc.date ?? 'Baru saja'}", style: const TextStyle(fontSize: 11)),
                      trailing: const Icon(Icons.chevron_right, size: 16, color: Colors.grey),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildCompactStat(String label, String value, Color color) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color)),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(fontSize: 10, color: Colors.grey.shade600, fontWeight: FontWeight.w500)),
      ],
    );
  }

  void _navigateToCategory(BuildContext context, List<MainCategory> categories, int index) {
    if (index < categories.length) {
      Navigator.push(context, MaterialPageRoute(builder: (context) => SubCategoryPage(category: categories[index])));
    }
  }
  Widget _buildAnalyticsSection(
      Map<String, int> monthlyCounts, 
      List<Map<String, dynamic>> topUploaders,
      List<AppProfile> profiles
  ) {
    if (monthlyCounts.isEmpty && topUploaders.isEmpty) return const SizedBox.shrink();

    // Prepare chart data
    List<FlSpot> spots = [];
    int i = 0;
    List<String> labels = [];
    double maxY = 0;
    
    monthlyCounts.forEach((key, value) {
      if (value > maxY) maxY = value.toDouble();
      spots.add(FlSpot(i.toDouble(), value.toDouble()));
      labels.add(key.split('-')[1]); // Month only
      i++;
    });
    
    // Dynamic interval calculation for clearer mobile view
    // Aim for ~5 horizontal lines
    if (maxY == 0) maxY = 5;
    double interval = (maxY / 5).ceilToDouble();
    if (interval < 1) interval = 1;
    // Round to nice numbers (e.g. 5, 10, 20) if large
    if (interval > 10) interval = (interval / 5).ceil() * 5.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeader(title: "Analitik Data"),
        const SizedBox(height: 14),
        
        // Growth Chart
        if (spots.isNotEmpty)
        Container(
          height: 250,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
             color: Colors.white, 
             borderRadius: BorderRadius.circular(20),
             boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 4))]
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
               const Text("Pertumbuhan Dokumen", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
               const SizedBox(height: 20),
               Expanded(
                 child: LineChart(
                   LineChartData(
                     gridData: FlGridData(
                       show: true,
                       drawVerticalLine: false,
                       horizontalInterval: interval,
                       getDrawingHorizontalLine: (value) {
                         return FlLine(color: Colors.grey.withValues(alpha: 0.1), strokeWidth: 1);
                       },
                     ),
                     titlesData: FlTitlesData(
                       leftTitles: AxisTitles(
                         sideTitles: SideTitles(
                           showTitles: true, 
                           reservedSize: 35, 
                           interval: interval,
                           getTitlesWidget: (value, meta) {
                             if (value == 0) return const Text('0', style: TextStyle(fontSize: 11, color: Colors.grey));
                             return Text(value.toInt().toString(), style: const TextStyle(fontSize: 11, color: Colors.grey));
                           },
                         ),
                       ),
                       bottomTitles: AxisTitles(
                         sideTitles: SideTitles(
                           showTitles: true,
                           interval: 1,
                           getTitlesWidget: (val, meta) {
                             if (val.toInt() >= 0 && val.toInt() < labels.length) {
                               return Padding(padding: const EdgeInsets.only(top: 8), child: Text(labels[val.toInt()], style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.black54)));
                             }
                             return const Text('');
                           },
                         ),
                       ),
                       rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                       topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                     ),
                     borderData: FlBorderData(show: false),
                     minX: 0,
                     maxX: (labels.length - 1).toDouble(),
                     minY: 0,
                     maxY: maxY * 1.1, // Add some top padding
                     lineBarsData: [
                       LineChartBarData(
                         spots: spots,
                         isCurved: true,
                         color: const Color(0xFF2F5FD0),
                         barWidth: 3,
                         dotData: const FlDotData(show: true),
                         belowBarData: BarAreaData(show: true, color: const Color(0xFF2F5FD0).withValues(alpha: 0.1)),
                       ),
                     ],
                   ),
                 ),
               ),
            ],
          ),
        ),
        
        if (topUploaders.isNotEmpty) ...[
          const SizedBox(height: 14),
          // Top Uploaders
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
               color: Colors.white, 
               borderRadius: BorderRadius.circular(20),
               boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 4))]
            ),
            child: Column(
               crossAxisAlignment: CrossAxisAlignment.start,
               children: [
                  const Text("Top Kontributor (Top 5 Uploaders)", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 16),
                  ...topUploaders.map((u) {
                    final profile = profiles.firstWhere((p) => p.id == u['id'], orElse: () => AppProfile(id: '', email: '-', fullName: 'Unknown', role: 'Staff'));
                    final count = u['count'] as int;
                    final maxCount = topUploaders.first['count'] as int;
                    
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 16,
                            backgroundColor: Colors.blue.withValues(alpha: 0.1),
                            child: Text(profile.fullName.substring(0, 1).toUpperCase(), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.blue)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(profile.fullName, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                                    Text("$count docs", style: const TextStyle(fontSize: 11, color: Colors.grey)),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                LinearProgressIndicator(
                                  value: maxCount > 0 ? count / maxCount : 0,
                                  backgroundColor: Colors.grey.withValues(alpha: 0.1),
                                  color: const Color(0xFF2F5FD0),
                                  minHeight: 6,
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
               ],
            ),
          ),
        ],
      ],
    );
  }
  Widget _buildStaggeredGrid(BuildContext context, List<MainCategory> categories, int pendingCount) {
    List<Widget> cards = [];
    
    // 1. Add Pending Card if applicable
    if (pendingCount > 0 && (SupabaseService.currentUserProfile?.isSuperAdmin ?? false)) {
      cards.add(_buildPendingCard(context, pendingCount));
    }
    
    // 2. Add Category Cards
    for (var cat in categories) {
      cards.add(_buildSummaryCard(context, cat));
    }

    if (cards.isEmpty) return const SizedBox.shrink();

    // 3. Build Staggered Layout (Pattern: Big, Small, Small, Big...)
    List<Widget> rows = [];
    int i = 0;
    while (i < cards.length) {
      int patternIndex = i % 3;
      
      if (patternIndex == 0) {
        // Big Card (Full Width)
        rows.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: SizedBox(
              width: double.infinity,
              height: 120, 
              child: cards[i],
            ),
          ),
        );
        i++;
      } else {
        // Small Cards (Row of 2)
        Widget item1 = cards[i];
        Widget? item2 = (i + 1 < cards.length) ? cards[i+1] : null;
        
        rows.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: SizedBox(
              height: 120, // Same height but shared width
              child: Row(
                children: [
                  Expanded(child: item1),
                  const SizedBox(width: 12),
                  Expanded(
                    child: item2 ?? const SizedBox.shrink(), 
                  ),
                ],
              ),
            ),
          ),
        );
        i += 2; 
      }
    }

    return Column(children: rows);
  }

  Widget _buildModelInfoSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeader(title: "Informasi Model AI (Hasil Train)"),
        const SizedBox(height: 14),
        FutureBuilder<ModelMetadata>(
          future: MlModelService().getLatestModelInfo(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: LinearProgressIndicator());
            }
            if (!snapshot.hasData) return const SizedBox.shrink();

            final model = snapshot.data!;
            return Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 15, offset: const Offset(0, 5))
                ],
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF2F5FD0).withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.auto_awesome, color: Color(0xFF2F5FD0), size: 28),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(model.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                            Text("Versi: ${model.version}", style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                          ],
                        ),
                      ),
                      ValueListenableBuilder<double>(
                        valueListenable: MlModelService().latestAccuracy,
                        builder: (context, currentAccuracy, _) {
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.green.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              "${(currentAccuracy * 100).toStringAsFixed(1)}% Akurasi",
                              style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const Divider(),
                  const SizedBox(height: 12),
                  _buildModelDetailRow(Icons.settings_suggest, "Framework", model.framework),
                  const SizedBox(height: 12),
                  _buildModelDetailRow(Icons.history, "Terakhir Train", "${model.lastRetrained.day}/${model.lastRetrained.month}/${model.lastRetrained.year}"),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildModelDetailRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.grey.shade500),
        const SizedBox(width: 12),
        Text(label, style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
        const Spacer(),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(width: 3, height: 16, decoration: BoxDecoration(color: const Color(0xFF2F5FD0), borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 8),
        Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF1E293B))),
      ],
    );
  }
}
