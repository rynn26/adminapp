import 'package:flutter/material.dart';
import '../models/document_category.dart';
import 'package:adminapp/services/remote/supabase_service.dart';
import 'package:adminapp/services/system/notification_service.dart';
import 'sub_category_page.dart';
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
      await Future.delayed(const Duration(milliseconds: 500));
    }

    final expiring = await SupabaseService.getExpiringDocuments();
    await NotificationService.checkForExpiringDocuments(expiring);

    final results = await Future.wait([
      SupabaseService.getCategories(),
      SupabaseService.getRecentDocuments(limit: 5),
      Future.value(expiring),
      if (SupabaseService.currentUserProfile == null)
        SupabaseService.getCurrentProfile()
      else
        Future.value(null),
    ]);
    return {
      'categories': results[0] as List<MainCategory>,
      'recentDocs': results[1] as List<DocumentItem>,
      'expiringDocs': results[2] as List<DocumentItem>,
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
                          style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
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
              
              return _buildContent(categories, recentDocs, expiringDocs);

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
                           style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, letterSpacing: -0.5, color: Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.grey.shade900)
                         ),
                         Text("${docs.length} dokumen membutuhkan perhatian", style: TextStyle(color: Theme.of(context).brightness == Brightness.dark ? Colors.white70 : Colors.grey.shade600, fontSize: 13)),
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
                                           style: TextStyle(color: Colors.red.shade700, fontSize: 14, fontWeight: FontWeight.w600)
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
      List<DocumentItem> expiringDocs,
  ) {

    final isAdmin = true;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 600;

        
        return RefreshIndicator(
          onRefresh: () async => _refresh(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(), // Ensure it's always scrollable for RefreshIndicator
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
                    const Text("Selamat Datang,", style: TextStyle(color: Colors.white, fontSize: 18)),
                    const SizedBox(height: 4),
                    Text(
                      (SupabaseService.currentUserProfile != null &&
                              SupabaseService.currentUserProfile!.fullName.isNotEmpty)
                        ? SupabaseService.currentUserProfile!.fullName
                        : (SupabaseService.currentUser?.email?.split('@').first ?? "User"),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 28)
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      "Administrator",
                      style: TextStyle(color: Colors.white70, fontSize: 16)
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(20)),
                      child: const Text(
                        "Document Management System",
                        style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              _SectionHeader(
                title: "Ringkasan Dokumen"
              ),
              const SizedBox(height: 14),
                
              _buildStaggeredGrid(context, categories),



              if (expiringDocs.isNotEmpty) ...[
                const SizedBox(height: 28),
                _SectionHeader(
                  title: "Segera Kadaluarsa",
                  onTap: expiringDocs.length > 3 ? () => _showExpiringSheet(expiringDocs) : null,
                ),
                const SizedBox(height: 14),
                ...expiringDocs.take(3).map((doc) => Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2)),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF3E0),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.schedule, color: Color(0xFFE65100), size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(doc.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16), maxLines: 1, overflow: TextOverflow.ellipsis),
                            const SizedBox(height: 2),
                            Text(doc.expiryDate ?? '-', style: TextStyle(color: Colors.grey.shade600, fontSize: 14)),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF3E0),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text("Segera", style: TextStyle(color: Color(0xFFE65100), fontSize: 12, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                )),
              ],


              const SizedBox(height: 28),
              _buildRecentActivitiesSection(
                recentDocs, 
                title: "Aktivitas Terbaru"
              ),

              const SizedBox(height: 110),
            ],
          ),
        ),
      );
    },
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
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 3))],
          border: Border.all(color: color.withOpacity(0.1)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(iconMap[category.iconName] ?? Icons.folder, color: color, size: 20),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${category.totalDocuments}', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color)),
                Text(
                  category.name.replaceFirst('Dokumen ', ''), 
                  style: const TextStyle(color: Colors.grey, fontSize: 14, fontWeight: FontWeight.w600), 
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





  Widget _buildRecentActivitiesSection(List<DocumentItem> docs, {String title = "Aktivitas Terbaru"}) {
    final displayDocs = docs.take(3).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(
          title: title,
          onTap: docs.length > 3 ? () => _showRecentSheet(docs) : null,
        ),
        const SizedBox(height: 14),
        if (docs.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2)),
              ],
            ),
            child: Column(
              children: [
                Icon(Icons.inbox_outlined, size: 36, color: Colors.grey.shade300),
                const SizedBox(height: 8),
                Text("Belum ada aktivitas", style: TextStyle(color: Colors.grey.shade500, fontSize: 13)),
              ],
            ),
          )
        else
          ...displayDocs.map((doc) {
            IconData icon;
            Color color;
            switch (doc.type) {
              case 'pdf': icon = Icons.picture_as_pdf; color = const Color(0xFFE53935); break;
              case 'excel': icon = Icons.table_chart; color = const Color(0xFF43A047); break;
              case 'image': icon = Icons.image; color = const Color(0xFFFB8C00); break;
              default: icon = Icons.description; color = const Color(0xFF1E88E5);
            }
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2)),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
                    child: Icon(icon, color: color, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(doc.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 2),
                        Text(doc.date ?? 'Baru saja', style: TextStyle(color: Colors.grey.shade500, fontSize: 14)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F5E9),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text("Uploaded", style: TextStyle(color: Color(0xFF2E7D32), fontSize: 10, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  void _showRecentSheet(List<DocumentItem> docs) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: const BoxDecoration(
          color: Color(0xFFF4F6FA),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 12),
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 16),
            const Text("Semua Aktivitas", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final doc = docs[index];
                  IconData icon;
                  Color color;
                  switch (doc.type) {
                    case 'pdf': icon = Icons.picture_as_pdf; color = const Color(0xFFE53935); break;
                    case 'excel': icon = Icons.table_chart; color = const Color(0xFF43A047); break;
                    case 'image': icon = Icons.image; color = const Color(0xFFFB8C00); break;
                    default: icon = Icons.description; color = const Color(0xFF1E88E5);
                  }
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2)),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
                          child: Icon(icon, color: color, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(doc.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
                              const SizedBox(height: 2),
                              Text(doc.date ?? 'Baru saja', style: TextStyle(color: Colors.grey.shade500, fontSize: 11)),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(color: const Color(0xFFE8F5E9), borderRadius: BorderRadius.circular(8)),
                          child: const Text("Uploaded", style: TextStyle(color: Color(0xFF2E7D32), fontSize: 12, fontWeight: FontWeight.bold)),
                        ),
                      ],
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

  Widget _buildStaggeredGrid(BuildContext context, List<MainCategory> categories) {
    List<Widget> cards = [];
    
    // Category Cards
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


  String _getRoleDisplayName(String role) {
    return "Administrator";
  }

} // End of _DashboardPageState


class _SectionHeader extends StatelessWidget {
  final String title;
  final VoidCallback? onTap;
  const _SectionHeader({required this.title, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(width: 3, height: 16, decoration: BoxDecoration(color: const Color(0xFF2F5FD0), borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 8),
        Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFF1E293B))),
        const Spacer(),
        if (onTap != null)
          GestureDetector(
            onTap: onTap,
            child: const Text("Lihat Semua", style: TextStyle(color: Color(0xFF2F5FD0), fontSize: 14, fontWeight: FontWeight.w600)),
          ),
      ],
    );
  }
}
