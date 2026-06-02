import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../models/document_category.dart';
import 'package:adminapp/services/remote/supabase_service.dart';

class StatusTrackerPage extends StatefulWidget {
  const StatusTrackerPage({super.key});

  @override
  State<StatusTrackerPage> createState() => _StatusTrackerPageState();
}

class _StatusTrackerPageState extends State<StatusTrackerPage> {
  String _selectedFilter = 'Semua';
  late Future<List<DocumentItem>> _docsFuture;
  final List<String> _filters = ['Semua', 'Aktif', 'Kadaluarsa'];

  @override
  void initState() {
    super.initState();
    _loadDocs();
  }

  void _loadDocs() {
    _docsFuture = SupabaseService.getMyDocuments(
      statusFilter: _selectedFilter == 'Semua' ? null : _selectedFilter,
    );
  }

  void _refresh() {
    setState(() => _loadDocs());
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Aktif': return const Color(0xFF43A047);
      case 'Kadaluarsa': return const Color(0xFFE53935);
      case 'Arsip': return Colors.grey;
      default: return Colors.grey;

    }
  }

  IconData _statusIcon(String status) {
    switch (status) {
      case 'Aktif': return Icons.check_circle;
      case 'Kadaluarsa': return Icons.warning_amber_rounded;
      case 'Arsip': return Icons.archive;
      default: return Icons.help_outline;

    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'Aktif': return 'Aktif';
      case 'Kadaluarsa': return 'Kadaluarsa';
      case 'Arsip': return 'Arsip';
      default: return status;

    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2F5FD0),
        elevation: 0,
        centerTitle: true,
        title: const Text("Status Dokumen", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(icon: const Icon(Icons.refresh, color: Colors.white), onPressed: _refresh),
        ],
      ),
      body: Column(
        children: [
          // Filter chips
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            color: Colors.white,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _filters.map((filter) {
                  final isSelected = _selectedFilter == filter;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(filter, style: TextStyle(
                        color: isSelected ? Colors.white : const Color(0xFF1E293B),
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        fontSize: 13,
                      )),
                      selected: isSelected,
                      onSelected: (selected) {
                        setState(() {
                          _selectedFilter = filter;
                          _loadDocs();
                        });
                      },
                      backgroundColor: Colors.grey.shade100,
                      selectedColor: const Color(0xFF2F5FD0),
                      showCheckmark: false,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      side: BorderSide.none,
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          // Document list
          Expanded(
            child: FutureBuilder<List<DocumentItem>>(
              future: _docsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }

                final docs = snapshot.data ?? [];
                if (docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.inbox_outlined, size: 64, color: Colors.grey.shade300),
                        const SizedBox(height: 12),
                        Text(
                          _selectedFilter == 'Semua'
                              ? "Belum ada dokumen yang di-upload"
                              : "Tidak ada dokumen berstatus \"$_selectedFilter\"",
                          style: TextStyle(color: Colors.grey.shade500, fontSize: 14),
                        ),
                      ],
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async => _refresh(),
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: docs.length,
                    itemBuilder: (context, index) => _buildDocCard(docs[index]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDocCard(DocumentItem doc) {
    final color = _statusColor(doc.status);
    final isRejected = doc.status == 'Ditolak';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        children: [
          // Main content
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // File type icon
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(_statusIcon(doc.status), color: color, size: 24),
                ),
                const SizedBox(width: 14),

                // Document info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(doc.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14), maxLines: 1, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 4),
                      Text("Diupload ${doc.date ?? 'Baru saja'}", style: TextStyle(color: Colors.grey.shade500, fontSize: 11)),
                    ],
                  ),
                ),

                // Status badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _statusLabel(doc.status),
                    style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),

          // Review notes (if approved with notes)
          if (doc.status == 'Aktif' && doc.reviewNotes != null && doc.reviewNotes!.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F5E9),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.comment, size: 16, color: Color(0xFF2E7D32)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        "Catatan: ${doc.reviewNotes}",
                        style: const TextStyle(fontSize: 12, color: Color(0xFF2E7D32)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
