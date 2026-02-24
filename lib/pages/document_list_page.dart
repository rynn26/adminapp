import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/document_category.dart';
import '../services/system/export_service.dart';
import '../services/remote/supabase_service.dart';
import '../core/widgets/app_dialogs.dart';
import 'document_review_page.dart';

class DocumentListPage extends StatefulWidget {
  final MainCategory mainCategory;
  final SubCategory subCategory;
  final DocumentType? documentType;

  const DocumentListPage({
    super.key,
    required this.mainCategory,
    required this.subCategory,
    this.documentType,
  });

  @override
  State<DocumentListPage> createState() => _DocumentListPageState();
}

class _DocumentListPageState extends State<DocumentListPage> {
  late List<DocumentItem> _documents;
  bool _isLoading = true;
  String _selectedStatus = 'Semua';
  DateTime? _selectedDate;

  Color get _categoryColor =>
      Color(int.parse('FF${widget.mainCategory.color}', radix: 16));

  @override
  void initState() {
    super.initState();
    _loadDocuments();
  }

  Future<void> _loadDocuments() async {
    setState(() => _isLoading = true);
    try {
      List<DocumentItem> docs;
      if (widget.documentType?.id != null) {
        docs = await SupabaseService.getDocumentsByType(widget.documentType!.id!);
      } else {
        docs = await SupabaseService.getDocuments(widget.subCategory.id!);
      }
      setState(() {
        _documents = docs;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _documents = [];
        _isLoading = false;
      });
      if (mounted) _showError('Gagal memuat dokumen: $e');
    }
  }

  // ============ CREATE ============
  void _showAddDialog() {
    final nameController = TextEditingController();
    final descriptionController = TextEditingController();
    String selectedType = 'pdf';
    DateTime? selectedExpiryDate;

    AppDialog.show(
      context: context,
      title: 'Tambah Dokumen',
      accentColor: _categoryColor,
      icon: Icon(Icons.add_circle_outline, color: _categoryColor, size: 32),
      content: StatefulBuilder(
        builder: (ctx, setDialogState) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Informasi Dokumen", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.grey)),
            const SizedBox(height: 12),
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: 'Nama Dokumen',
                hintText: 'e.g. Laporan Akhir Proyek',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                prefixIcon: Icon(Icons.description, color: _categoryColor),
                filled: true,
                fillColor: _categoryColor.withOpacity(0.05),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: descriptionController,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'Deskripsi',
                hintText: 'Tambahkan catatan jika perlu...',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                prefixIcon: Icon(Icons.notes, color: _categoryColor),
              ),
            ),
            const SizedBox(height: 20),
            const Text("Tipe File", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.grey)),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: selectedType,
              decoration: InputDecoration(
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              ),
              items: const [
                DropdownMenuItem(value: 'pdf', child: Text('PDF Document')),
                DropdownMenuItem(value: 'excel', child: Text('Excel Spreadsheet')),
                DropdownMenuItem(value: 'word', child: Text('Word Document')),
                DropdownMenuItem(value: 'image', child: Text('Image File')),
              ],
              onChanged: (v) => setDialogState(() => selectedType = v ?? 'pdf'),
            ),
            const SizedBox(height: 20),
            const Text("Tanggal Kadaluarsa (Opsional)", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.grey)),
            const SizedBox(height: 12),
            InkWell(
              onTap: () async {
                final date = await showDatePicker(
                  context: ctx,
                  initialDate: DateTime.now().add(const Duration(days: 365)),
                  firstDate: DateTime.now(),
                  lastDate: DateTime(2045),
                  builder: (context, child) {
                    return Theme(
                      data: Theme.of(context).copyWith(
                        colorScheme: ColorScheme.light(primary: _categoryColor),
                      ),
                      child: child!,
                    );
                  },
                );
                if (date != null) setDialogState(() => selectedExpiryDate = date);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade400),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Icon(Icons.calendar_today_rounded, size: 18, color: _categoryColor),
                    const SizedBox(width: 12),
                    Text(
                      selectedExpiryDate == null 
                        ? 'Pilih Tanggal' 
                        : '${selectedExpiryDate!.day}/${selectedExpiryDate!.month}/${selectedExpiryDate!.year}',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    const Spacer(),
                    Icon(Icons.calendar_today_rounded, size: 18, color: Colors.grey.shade400),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Batal', style: TextStyle(color: Colors.grey.shade600)),
        ),
        const SizedBox(width: 8),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: _categoryColor,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          ),
          onPressed: () async {
            if (nameController.text.trim().isEmpty) return;
            Navigator.pop(context);
            try {
              await SupabaseService.addDocument(
                documentTypeId: widget.documentType?.id ?? '',
                subCategoryId: widget.subCategory.id,
                name: nameController.text.trim(),
                description: descriptionController.text.trim(),
                type: selectedType,
                expiryDate: selectedExpiryDate,
              );
              _showSuccess('Dokumen berhasil ditambahkan');
              _loadDocuments();
            } catch (e) {
              _showError('Gagal menambah: $e');
            }
          },
          child: const Text('Simpan Dokumen', style: TextStyle(fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }

  // ============ UPDATE ============
  void _showEditDialog(DocumentItem doc) {
    final nameController = TextEditingController(text: doc.name);
    String selectedType = doc.type;
    String selectedStatus = doc.status;
    DateTime? editExpiryDate = doc.expiryDate != null ? DateTime.tryParse(doc.expiryDate!) : null;

    AppDialog.show(
      context: context,
      title: 'Edit Dokumen',
      accentColor: _categoryColor,
      icon: Icon(Icons.edit_note_rounded, color: _categoryColor, size: 32),
      content: StatefulBuilder(
        builder: (ctx, setDialogState) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: 'Nama Dokumen',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                prefixIcon: Icon(Icons.description, color: _categoryColor),
              ),
            ),
            const SizedBox(height: 20),
            const Text("Klasifikasi", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.grey)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: selectedType,
                    decoration: InputDecoration(
                      labelText: 'Tipe',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'pdf', child: Text('PDF')),
                      DropdownMenuItem(value: 'excel', child: Text('Excel')),
                      DropdownMenuItem(value: 'word', child: Text('Word')),
                      DropdownMenuItem(value: 'image', child: Text('Image')),
                    ],
                    onChanged: (v) => setDialogState(() => selectedType = v ?? 'pdf'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: selectedStatus,
                    decoration: InputDecoration(
                      labelText: 'Status',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'Aktif', child: Text('Aktif')),
                      DropdownMenuItem(value: 'Arsip', child: Text('Arsip')),
                      DropdownMenuItem(value: 'Kadaluarsa', child: Text('Kadaluarsa')),
                    ],
                    onChanged: (v) => setDialogState(() => selectedStatus = v ?? 'Aktif'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Text("Tanggal Kadaluarsa", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.grey)),
            const SizedBox(height: 12),
            InkWell(
              onTap: () async {
                final date = await showDatePicker(
                  context: ctx,
                  initialDate: editExpiryDate ?? DateTime.now().add(const Duration(days: 365)),
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2045),
                  builder: (context, child) {
                    return Theme(
                      data: Theme.of(context).copyWith(
                        colorScheme: ColorScheme.light(primary: _categoryColor),
                      ),
                      child: child!,
                    );
                  },
                );
                if (date != null) setDialogState(() => editExpiryDate = date);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade400),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Icon(Icons.calendar_today_rounded, size: 18, color: _categoryColor),
                    const SizedBox(width: 12),
                    Text(
                      editExpiryDate == null 
                        ? 'Pilih Tanggal' 
                        : '${editExpiryDate!.day}/${editExpiryDate!.month}/${editExpiryDate!.year}',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    const Spacer(),
                    Icon(Icons.calendar_today_rounded, size: 18, color: Colors.grey.shade400),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Batal', style: TextStyle(color: Colors.grey.shade600)),
        ),
        const SizedBox(width: 8),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: _categoryColor,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          ),
          onPressed: () async {
            if (nameController.text.trim().isEmpty) return;
            Navigator.pop(context);
            try {
              await SupabaseService.updateDocument(
                documentId: doc.id!,
                name: nameController.text.trim(),
                type: selectedType,
                status: selectedStatus,
                expiryDate: editExpiryDate,
              );
              _showSuccess('Dokumen berhasil diupdate');
              _loadDocuments();
            } catch (e) {
              _showError('Gagal update: $e');
            }
          },
          child: const Text('Update Data', style: TextStyle(fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }

  // ============ DELETE ============
  void _showDeleteDialog(DocumentItem doc) {
    AppDialog.showConfirm(
      context: context,
      title: 'Hapus Dokumen?',
      isDestructive: true,
      message: 'Kamu akan menghapus "${doc.name}". File ini akan terhapus permanen dari sistem.',
      confirmLabel: 'Ya, Hapus',
    ).then((confirmed) async {
      if (confirmed == true) {
        try {
          final result = await SupabaseService.deleteDocument(doc.id!);
          result.when(
            success: (_) {
              _showSuccess('Dokumen berhasil dihapus');
              _loadDocuments();
            },
            failure: (error) {
              _showError('Gagal hapus: ${error.message}');
            },
          );
        } catch (e) {
          _showError('Gagal hapus: $e');
        }
      }
    });
  }

  void _showSuccess(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.green, behavior: SnackBarBehavior.floating),
    );
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red, behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        backgroundColor: _categoryColor,
        elevation: 0,
        title: Text(
          widget.documentType?.name ?? widget.subCategory.name,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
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
      // ✅ FAB untuk tambah dokumen
      floatingActionButton: FloatingActionButton(
        backgroundColor: _categoryColor,
        onPressed: _showAddDialog,
        child: const Icon(Icons.add, color: Colors.white),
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
                color: _categoryColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _categoryColor.withValues(alpha: 0.2)),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: _categoryColor, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      widget.documentType != null
                        ? '${widget.mainCategory.name} > ${widget.subCategory.name} > ${widget.documentType!.name}'
                        : '${widget.mainCategory.name} > ${widget.subCategory.name}',
                      style: TextStyle(color: _categoryColor, fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            Row(
              children: [
                Text(
                  'Daftar Dokumen (${_isLoading ? '...' : _getFilteredDocuments().length})',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                IconButton(
                  icon: Icon(
                    (_selectedStatus != 'Semua' || _selectedDate != null)
                        ? Icons.filter_alt
                        : Icons.filter_alt_outlined,
                    size: 20,
                    color: (_selectedStatus != 'Semua' || _selectedDate != null)
                        ? _categoryColor
                        : null,
                  ),
                  onPressed: _showFilterSheet,
                  tooltip: 'Filter',
                ),
                IconButton(
                  icon: const Icon(Icons.refresh, size: 20),
                  onPressed: _loadDocuments,
                  tooltip: 'Refresh',
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Document list
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _getFilteredDocuments().isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.folder_open, size: 60, color: Colors.grey),
                              const SizedBox(height: 12),
                              const Text('Tidak ada dokumen yang sesuai filter', style: TextStyle(color: Colors.grey, fontSize: 14)),
                            ],
                          ),
                        )
                      : ListView.builder(
                          itemCount: _getFilteredDocuments().length,
                          itemBuilder: (context, index) => _buildDocumentCard(context, _getFilteredDocuments()[index], index),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDocumentCard(BuildContext context, DocumentItem doc, int index) {
    IconData fileIcon;
    Color iconColor;

    switch (doc.type) {
      case 'pdf': fileIcon = Icons.picture_as_pdf; iconColor = Colors.red; break;
      case 'excel': fileIcon = Icons.table_chart; iconColor = Colors.green; break;
      case 'word': fileIcon = Icons.description; iconColor = Colors.blue; break;
      case 'image': fileIcon = Icons.image; iconColor = Colors.orange; break;
      default: fileIcon = Icons.insert_drive_file; iconColor = Colors.grey;
    }

    final canReview = doc.type != 'excel';

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: canReview ? () => _openReview(doc) : null,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 3))],
        ),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          leading: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: (doc.type == 'image' && doc.fileUrl != null)
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      doc.fileUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Icon(fileIcon, color: iconColor),
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return Center(
                          child: SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              value: loadingProgress.expectedTotalBytes != null
                                  ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                                  : null,
                            ),
                          ),
                        );
                      },
                    ),
                  )
                : Icon(fileIcon, color: iconColor),
          ),
          title: Text(doc.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
          subtitle: Row(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 4),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: doc.type == 'pdf' ? Colors.red.shade50 : doc.type == 'excel' ? Colors.green.shade50 : doc.type == 'image' ? Colors.orange.shade50 : Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(doc.type.toUpperCase(), style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: iconColor)),
              ),
              const SizedBox(width: 8),
              Container(
                margin: const EdgeInsets.only(top: 4),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: doc.status == 'Aktif' 
                    ? Colors.green.shade50 
                    : doc.status == 'Kadaluarsa' 
                      ? Colors.brown.shade50 
                      : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  doc.status, 
                  style: TextStyle(
                    fontSize: 10, 
                    fontWeight: FontWeight.bold, 
                    color: doc.status == 'Aktif' 
                      ? Colors.green 
                      : doc.status == 'Kadaluarsa' 
                        ? Colors.brown 
                        : Colors.grey
                  )
                ),
              ),
              if (canReview) ...[const SizedBox(width: 8), Icon(Icons.visibility, size: 14, color: Colors.grey.shade400)],
            ],
          ),
          trailing: PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: Colors.grey),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            onSelected: (value) {
              if (value == 'review') _openReview(doc);
              if (value == 'edit') _showEditDialog(doc);
              if (value == 'delete') _showDeleteDialog(doc);
              if (value == 'download') {
                if (doc.fileUrl != null) {
                  launchUrl(Uri.parse(doc.fileUrl!), mode: LaunchMode.externalApplication);
                } else {
                  _showError('Link file tidak tersedia');
                }
              }
            },
            itemBuilder: (context) => [
              if (canReview) const PopupMenuItem(
                value: 'review',
                child: Row(children: [Icon(Icons.visibility, color: Colors.teal, size: 20), SizedBox(width: 8), Text('Review')]),
              ),
              const PopupMenuItem(
                value: 'edit',
                child: Row(children: [Icon(Icons.edit, color: Colors.blue, size: 20), SizedBox(width: 8), Text('Edit')]),
              ),
              const PopupMenuItem(
                value: 'download',
                child: Row(children: [Icon(Icons.download, color: Colors.green, size: 20), SizedBox(width: 8), Text('Simpan File Asli')]),
              ),
              const PopupMenuItem(
                value: 'delete',
                child: Row(children: [Icon(Icons.delete, color: Colors.red, size: 20), SizedBox(width: 8), Text('Hapus')]),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openReview(DocumentItem doc) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DocumentReviewPage(
          document: doc,
          categoryName: widget.mainCategory.name,
          subCategoryName: widget.subCategory.name,
          categoryColor: _categoryColor,
        ),
      ),
    ).then((_) => _loadDocuments());
  }

  List<DocumentItem> _getFilteredDocuments() {
    return _documents.where((doc) {
      final matchesStatus = _selectedStatus == 'Semua' || doc.status == _selectedStatus;
      bool matchesDate = true;
      if (_selectedDate != null && doc.date != null) {
        try {
          final docDate = DateTime.parse(doc.date!);
          matchesDate = docDate.year == _selectedDate!.year && docDate.month == _selectedDate!.month;
        } catch (_) {
          matchesDate = false;
        }
      }
      return matchesStatus && matchesDate;
    }).toList();
  }

  void _showFilterSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => Container(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 20, offset: const Offset(0, -5))
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle
              Center(
                child: Container(
                  width: 50,
                  height: 5,
                  margin: const EdgeInsets.only(bottom: 24),
                  decoration: BoxDecoration(
                    color: Colors.grey.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(2.5),
                  ),
                ),
              ),
              
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Filter Dokumen", 
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -0.5, color: Colors.grey.shade900)
                      ),
                      Text("Atur pencarian dokumen kamu", style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                    ],
                  ),
                  TextButton.icon(
                    onPressed: () {
                      setState(() {
                        _selectedStatus = 'Semua';
                        _selectedDate = null;
                      });
                      Navigator.pop(context);
                    },
                    icon: const Icon(Icons.restart_alt_rounded, size: 18, color: Colors.red),
                    label: const Text("Reset", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      backgroundColor: Colors.red.withOpacity(0.05),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),
              
              const Text("Berdasarkan Status", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Colors.black87)),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: ['Semua', 'Aktif', 'Kadaluarsa', 'Arsip'].map((status) {
                  final isSelected = _selectedStatus == status;
                  return InkWell(
                    onTap: () {
                      setState(() => _selectedStatus = status);
                      setSheetState(() {});
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      decoration: BoxDecoration(
                        color: isSelected ? _categoryColor : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSelected ? _categoryColor : Colors.grey.shade300,
                          width: 1.5,
                        ),
                        boxShadow: isSelected ? [
                          BoxShadow(color: _categoryColor.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4))
                        ] : [],
                      ),
                      child: Text(
                        status,
                        style: TextStyle(
                          color: isSelected ? Colors.white : Colors.grey.shade700,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              
              const SizedBox(height: 32),
              const Text("Berdasarkan Waktu", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Colors.black87)),
              const SizedBox(height: 16),
              InkWell(
                onTap: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: _selectedDate ?? DateTime.now(),
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now(),
                    builder: (context, child) {
                      return Theme(
                        data: Theme.of(context).copyWith(
                          colorScheme: ColorScheme.light(primary: _categoryColor),
                        ),
                        child: child!,
                      );
                    },
                  );
                  if (date != null) {
                    setState(() => _selectedDate = date);
                    setSheetState(() {});
                  }
                },
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey.shade300, width: 1.5),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.calendar_month_rounded, color: _categoryColor),
                      const SizedBox(width: 16),
                      Text(
                        _selectedDate == null 
                          ? "Pilih Bulan & Tahun" 
                          : "${_selectedDate!.month}/${_selectedDate!.year}",
                        style: TextStyle(
                          color: _selectedDate == null ? Colors.grey.shade500 : Colors.black87,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.grey.shade400),
                    ],
                  ),
                ),
              ),
              
              const SizedBox(height: 40),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _categoryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    elevation: 8,
                    shadowColor: _categoryColor.withOpacity(0.4),
                  ),
                  child: const Text("Terapkan Filter", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _handleExport(String type) {
    if (type == 'pdf') {
      ExportService.exportToPdf(title: widget.subCategory.name, subTitle: widget.mainCategory.name, documents: _documents);
    } else {
      ExportService.exportToExcel(title: widget.subCategory.name, subTitle: widget.mainCategory.name, documents: _documents);
    }
  }
}
