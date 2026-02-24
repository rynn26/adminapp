import 'package:flutter/material.dart';
import '../models/document_category.dart';
import '../services/system/export_service.dart';
import 'document_type_page.dart';

class SubCategoryPage extends StatelessWidget {
  final MainCategory category;

  const SubCategoryPage({super.key, required this.category});

  Color get _categoryColor => Color(int.parse('FF${category.color}', radix: 16));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        backgroundColor: _categoryColor,
        elevation: 0,
        title: Text(
          category.name,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.download, color: Colors.white),
            onSelected: (value) => _handleExport(value),
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'pdf', child: Text('Export PDF')),
              const PopupMenuItem(value: 'excel', child: Text('Export Excel')),
            ],
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header info card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    _categoryColor,
                    _categoryColor.withValues(alpha: 0.7),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    category.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${category.subCategories.length} sub-kategori • ${category.totalDocuments} dokumen',
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            const Text(
              'Sub-Kategori',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 12),

            // Sub-category list
            Expanded(
              child: ListView.builder(
                itemCount: category.subCategories.length,
                itemBuilder: (context, index) {
                  final sub = category.subCategories[index];
                  return _buildSubCategoryCard(context, sub, index);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubCategoryCard(
      BuildContext context, SubCategory sub, int index) {
    final iconMap = {
      'assignment': Icons.assignment,
      'summarize': Icons.summarize,
      'business': Icons.business,
      'account_balance': Icons.account_balance,
      'receipt_long': Icons.receipt_long,
      'corporate_fare': Icons.corporate_fare,
    };

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => DocumentTypePage(
              mainCategory: category,
              subCategory: sub,
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _categoryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                iconMap[sub.icon] ?? Icons.folder,
                color: _categoryColor,
                size: 28,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    sub.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${sub.documentTypes.length} kategori • ${sub.documents.length} dokumen',
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              size: 16,
              color: Colors.grey.shade400,
            ),
          ],
        ),
      ),
    );
  }

  void _handleExport(String type) {
    // Combine all documents from all sub-categories
    final allDocs = <DocumentItem>[];
    for (final sub in category.subCategories) {
      allDocs.addAll(sub.documents);
    }

    if (type == 'pdf') {
      ExportService.exportToPdf(
        title: category.name,
        subTitle: category.description,
        documents: allDocs,
      );
    } else {
      ExportService.exportToExcel(
        title: category.name,
        subTitle: category.description,
        documents: allDocs,
      );
    }
  }
}
