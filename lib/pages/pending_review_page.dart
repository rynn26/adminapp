import 'package:flutter/material.dart';
import '../models/document_category.dart';
import 'package:adminapp/services/remote/supabase_service.dart';
import 'document_review_page.dart';

class PendingReviewPage extends StatefulWidget {
  const PendingReviewPage({super.key});

  @override
  State<PendingReviewPage> createState() => _PendingReviewPageState();
}

class _PendingReviewPageState extends State<PendingReviewPage> {
  late Future<List<DocumentItem>> _pendingDocsFuture;

  @override
  void initState() {
    super.initState();
    _pendingDocsFuture = SupabaseService.getPendingDocuments();
  }

  void _refresh() {
    setState(() {
      _pendingDocsFuture = SupabaseService.getPendingDocuments();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        backgroundColor: Colors.orange,
        elevation: 0,
        title: const Text('Review Diperlukan', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _refresh),
        ],
      ),
      body: FutureBuilder<List<DocumentItem>>(
        future: _pendingDocsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Gagal Memuat Data: ${snapshot.error}'));
          }

          final docs = snapshot.data ?? [];
          if (docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_circle_outline, size: 80, color: Colors.green.withValues(alpha: 0.3)),
                  const SizedBox(height: 16),
                  const Text("Semua bersih!", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const Text("Tidak ada dokumen yang menunggu review.", style: TextStyle(color: Colors.grey)),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, index) => _buildPendingCard(docs[index]),
          );
        },
      ),
    );
  }

  Widget _buildPendingCard(DocumentItem doc) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 0,
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: Colors.orange.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
          child: Icon(
            doc.type == 'pdf' ? Icons.picture_as_pdf : Icons.description,
            color: Colors.orange,
          ),
        ),
        title: Text(doc.name, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('Diunggah pada ${doc.date ?? "-"}'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => DocumentReviewPage(
                document: doc,
                categoryName: 'Review',
                subCategoryName: 'Pending',
                categoryColor: Colors.orange,
              ),
            ),
          );
          if (result == true) _refresh();
        },
      ),
    );
  }
}
