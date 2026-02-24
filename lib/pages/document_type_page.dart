import 'package:flutter/material.dart';
import '../models/document_category.dart';
import '../services/system/export_service.dart';
import 'document_list_page.dart';

/// Halaman yang menampilkan daftar Document Types (kotak bawah diagram)
/// Contoh: di bawah "Laporan Perencanaan" ada Gambar DED, RAB, Spektek, dll.
class DocumentTypePage extends StatelessWidget {
  final MainCategory mainCategory;
  final SubCategory subCategory;

  const DocumentTypePage({
    super.key,
    required this.mainCategory,
    required this.subCategory,
  });

  Color get _categoryColor =>
      Color(int.parse('FF${mainCategory.color}', radix: 16));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        backgroundColor: _categoryColor,
        elevation: 0,
        title: Text(
          subCategory.name,
          style: const TextStyle(
              color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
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
            // Breadcrumb
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    _categoryColor,
                    _categoryColor.withValues(alpha: 0.7),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${mainCategory.name} > ${subCategory.name}',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${subCategory.documentTypes.length} kategori dokumen',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            const Text(
              'Kategori Dokumen',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 14),

            // Document types grid
            Expanded(
              child: subCategory.documentTypes.isEmpty
                  ? const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.folder_open, size: 60, color: Colors.grey),
                          SizedBox(height: 12),
                          Text(
                            'Belum ada kategori dokumen',
                            style: TextStyle(color: Colors.grey, fontSize: 14),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: subCategory.documentTypes.length,
                      itemBuilder: (context, index) {
                        final docType = subCategory.documentTypes[index];
                        return _buildDocumentTypeCard(context, docType, index);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDocumentTypeCard(
      BuildContext context, DocumentType docType, int index) {
    // Alternate colors for visual variety
    final colors = [
      _categoryColor,
      _categoryColor.withValues(alpha: 0.8),
      _categoryColor.withValues(alpha: 0.6),
    ];
    final cardColor = colors[index % colors.length];

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => DocumentListPage(
              mainCategory: mainCategory,
              subCategory: subCategory,
              documentType: docType,
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: cardColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(
                  '${index + 1}',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: cardColor,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    docType.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  if (docType.description.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      docType.description,
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: cardColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${docType.documents.length} file',
                      style: TextStyle(
                        color: cardColor,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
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
    final allDocs = <DocumentItem>[];
    for (final dt in subCategory.documentTypes) {
      allDocs.addAll(dt.documents);
    }

    if (type == 'pdf') {
      ExportService.exportToPdf(
        title: subCategory.name,
        subTitle: mainCategory.name,
        documents: allDocs,
      );
    } else {
      ExportService.exportToExcel(
        title: subCategory.name,
        subTitle: mainCategory.name,
        documents: allDocs,
      );
    }
  }
}
