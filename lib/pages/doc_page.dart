import 'package:flutter/material.dart';
import '../models/document_category.dart';
import 'sub_category_page.dart';
import 'package:adminapp/services/remote/supabase_service.dart';
import 'document_review_page.dart';

class DocumentsPage extends StatefulWidget {
  const DocumentsPage({super.key});

  @override
  State<DocumentsPage> createState() => _DocumentsPageState();
}

class _DocumentsPageState extends State<DocumentsPage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  List<DocumentItem> _searchResults = [];
  bool _isSearching = false;
  late Future<List<MainCategory>> _categoriesFuture;

  @override
  void initState() {
    super.initState();
    _categoriesFuture = SupabaseService.getCategories();
  }

  void _refresh() {
    setState(() {
      _categoriesFuture = SupabaseService.getCategories();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2F5FD0),
        elevation: 0,
        title: const Text("Dokumen", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        centerTitle: true,
        actions: [
          IconButton(icon: const Icon(Icons.refresh, color: Colors.white), onPressed: _refresh),
        ],
      ),
      body: FutureBuilder<List<MainCategory>>(
        future: _categoriesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 50, color: Colors.red),
                  const SizedBox(height: 12),
                  Text('Gagal memuat data', style: const TextStyle(color: Colors.grey)),
                  const SizedBox(height: 16),
                  ElevatedButton(onPressed: _refresh, child: const Text('Coba Lagi')),
                ],
              ),
            );
          }

          final categories = snapshot.data ?? [];
          final filteredCategories = _searchQuery.isEmpty
              ? categories
              : categories.where((cat) {
                  final matchName = cat.name.toLowerCase().contains(_searchQuery.toLowerCase());
                  final matchSub = cat.subCategories.any((sub) =>
                      sub.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                      sub.documents.any((doc) => doc.name.toLowerCase().contains(_searchQuery.toLowerCase())));
                  return matchName || matchSub;
                }).toList();

          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Search bar
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4))],
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) async {
                      setState(() {
                        _searchQuery = value;
                        if (value.length < 3) {
                          _searchResults = [];
                          _isSearching = false;
                        }
                      });
                      
                      if (value.length >= 3) {
                        setState(() => _isSearching = true);
                        try {
                          final results = await SupabaseService.searchDocuments(value);
                          setState(() {
                            _searchResults = results;
                            _isSearching = false;
                          });
                        } catch (_) {
                          setState(() => _isSearching = false);
                        }
                      }
                    },
                    decoration: const InputDecoration(
                      hintText: "Cari kategori atau dokumen...",
                      prefixIcon: Icon(Icons.search, color: Color(0xFF2F5FD0)),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(vertical: 15),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Text(
                      _searchQuery.length >= 3 ? "Hasil Pencarian Dokumen" : "Kategori Dokumen", 
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)
                    ),
                    const Spacer(),
                    if (_searchQuery.length < 3)
                      Text("${filteredCategories.length} kategori", style: const TextStyle(color: Colors.grey, fontSize: 12)),
                  ],
                ),
                const SizedBox(height: 14),

                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () async => _refresh(),
                    child: _searchQuery.length >= 3
                        ? _isSearching
                            ? const Center(child: CircularProgressIndicator())
                            : _searchResults.isEmpty
                                ? SingleChildScrollView(
                                    physics: const AlwaysScrollableScrollPhysics(),
                                    child: SizedBox(
                                      height: MediaQuery.of(context).size.height * 0.5,
                                      child: const Center(
                                        child: Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Icon(Icons.search_off, size: 50, color: Colors.grey),
                                            SizedBox(height: 10),
                                            Text("Dokumen tidak ditemukan", style: TextStyle(color: Colors.grey)),
                                          ],
                                        ),
                                      ),
                                    ),
                                  )
                                : ListView.builder(
                                    physics: const AlwaysScrollableScrollPhysics(),
                                    itemCount: _searchResults.length,
                                    itemBuilder: (context, index) => _buildSearchResultCard(context, _searchResults[index]),
                                  )
                        : filteredCategories.isEmpty
                            ? SingleChildScrollView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                child: SizedBox(
                                  height: MediaQuery.of(context).size.height * 0.5,
                                  child: const Center(
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.search_off, size: 50, color: Colors.grey),
                                        SizedBox(height: 10),
                                        Text("Kategori tidak ditemukan", style: TextStyle(color: Colors.grey)),
                                      ],
                                    ),
                                  ),
                                ),
                              )
                            : GridView.builder(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.fromLTRB(12, 12, 12, 110),
                                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2, 
                                  crossAxisSpacing: 12, 
                                  mainAxisSpacing: 12, 
                                  childAspectRatio: 0.82,
                                ),
                                itemCount: filteredCategories.length,
                                itemBuilder: (context, index) => _buildCategoryCard(context, filteredCategories[index]),
                              ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSearchResultCard(BuildContext context, DocumentItem doc) {
    IconData icon;
    Color color;
    switch (doc.type) {
      case 'pdf': icon = Icons.picture_as_pdf; color = Colors.red; break;
      case 'excel': icon = Icons.table_chart; color = Colors.green; break;
      case 'image': icon = Icons.image; color = Colors.orange; break;
      default: icon = Icons.description; color = Colors.blue;
    }

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        title: Text(doc.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        subtitle: Text('Status: ${doc.status} • ${doc.date ?? "Baru saja"}', style: const TextStyle(fontSize: 14)),
        trailing: const Icon(Icons.chevron_right, color: Colors.grey),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => DocumentReviewPage(
                document: doc,
                categoryName: 'Hasil Search',
                subCategoryName: 'Global',
                categoryColor: const Color(0xFF2F5FD0),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCategoryCard(BuildContext context, MainCategory category) {
    final color = Color(int.parse('FF${category.color}', radix: 16));
    final iconMap = {'engineering': Icons.engineering, 'visibility': Icons.visibility, 'admin_panel_settings': Icons.admin_panel_settings, 'business_center': Icons.business_center};

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => SubCategoryPage(category: category))),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 12, offset: const Offset(0, 5))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
              child: Icon(iconMap[category.iconName] ?? Icons.folder, color: color, size: 24),
            ),
            const Spacer(),
            Text(category.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14), maxLines: 2, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 4),
            Row(
              children: [
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(6)),
                    child: Text('${category.subCategories.length} sub', style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(6)),
                    child: Text('${category.totalDocuments} dok', style: TextStyle(color: Colors.grey.shade600, fontSize: 11, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
