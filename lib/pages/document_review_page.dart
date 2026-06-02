import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:url_launcher/url_launcher.dart';
import '../models/document_category.dart';
import 'package:adminapp/services/remote/supabase_service.dart';
import '../core/widgets/app_dialogs.dart';
import '../core/logging/app_logger.dart';

class DocumentReviewPage extends StatefulWidget {
  final DocumentItem document;
  final String categoryName;
  final String subCategoryName;
  final Color categoryColor;

  const DocumentReviewPage({
    super.key,
    required this.document,
    required this.categoryName,
    required this.subCategoryName,
    required this.categoryColor,
  });

  @override
  State<DocumentReviewPage> createState() => _DocumentReviewPageState();
}

class _DocumentReviewPageState extends State<DocumentReviewPage> {
  bool _isEditing = false;
  late TextEditingController _nameController;
  late String _currentStatus;
  late bool _isAiVerified;
  String? _aiGroundTruth;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.document.name);
    _currentStatus = widget.document.status;
    _isAiVerified = widget.document.isAiVerified;
    _aiGroundTruth = widget.document.aiGroundTruth;
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Aktif': return Colors.green;
      case 'Arsip': return Colors.grey;
      case 'Pending': return Colors.orange;
      case 'Ditolak': return Colors.red;
      case 'Kadaluarsa': return Colors.brown;
      default: return Colors.blue;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  IconData get _fileIcon {
    switch (widget.document.type) {
      case 'pdf': return Icons.picture_as_pdf;
      case 'image': return Icons.image;
      case 'word': return Icons.description;
      default: return Icons.insert_drive_file;
    }
  }

  Color get _fileColor {
    switch (widget.document.type) {
      case 'pdf': return Colors.red;
      case 'image': return Colors.orange;
      case 'word': return Colors.blue;
      default: return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        backgroundColor: widget.categoryColor,
        elevation: 0,
        title: const Text('Review Dokumen', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20)),
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          if (widget.document.fileUrl != null)
            IconButton(
              icon: const Icon(Icons.download, color: Colors.white),
              tooltip: 'Simpan / Download File Asli',
              onPressed: _openInBrowser,
            ),
          IconButton(
            icon: Icon(_isEditing ? Icons.close : Icons.edit, color: Colors.white),
            tooltip: _isEditing ? 'Batal edit' : 'Edit',
            onPressed: () => setState(() {
              _isEditing = !_isEditing;
              if (!_isEditing) {
                _nameController.text = widget.document.name;
                _currentStatus = widget.document.status;
              }
            }),
          ),
        ],
      ),
      body: Column(
        children: [
          // Document info card
          Container(
            width: double.infinity,
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 12, offset: const Offset(0, 4))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Breadcrumb
                Text(
                  '${widget.categoryName} > ${widget.subCategoryName}',
                  style: TextStyle(color: widget.categoryColor, fontSize: 16, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 12),

                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: _fileColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(14)),
                      child: Icon(_fileIcon, color: _fileColor, size: 28),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Dokumen",
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500, color: Colors.grey),
                          ),
                          const SizedBox(height: 4),
                          _isEditing
                              ? TextField(
                                  controller: _nameController,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
                                  decoration: InputDecoration(
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                  ),
                                )
                              : Text(
                                  _nameController.text,
                                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                                ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Tags row
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _buildTag(widget.document.type.toUpperCase(), _fileColor),
                    _isEditing
                        ? DropdownButton<String>(
                            value: _currentStatus,
                            underline: const SizedBox(),
                            borderRadius: BorderRadius.circular(10),
                            items: const [
                              DropdownMenuItem(value: 'Aktif', child: Text('Aktif', style: TextStyle(fontSize: 16))),
                              DropdownMenuItem(value: 'Arsip', child: Text('Arsip', style: TextStyle(fontSize: 16))),
                              DropdownMenuItem(value: 'Kadaluarsa', child: Text('Kadaluarsa', style: TextStyle(fontSize: 16))),
                            ],

                            onChanged: (v) => setState(() => _currentStatus = v ?? 'Aktif'),
                          )
                        : _buildTag(widget.document.status, _getStatusColor(widget.document.status)),
                    if (widget.document.fileUrl != null)
                      _buildTag('File Tersedia', Colors.teal),
                  ],
                ),

                // Save button when editing
                if (_isEditing) ...[
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.save),
                      label: const Text('Simpan Perubahan'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: widget.categoryColor,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: _saveChanges,
                    ),
                  ),
                ] else if (widget.document.status == 'Kadaluarsa') ...[
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Colors.brown.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.brown.withValues(alpha: 0.1))),
                    child: const Text("Dokumen ini telah kadaluarsa.", style: TextStyle(fontSize: 16, color: Colors.brown, fontWeight: FontWeight.bold)),
                  ),
                ],

              ],
            ),
          ),

          // AI Labeling Section Removed for Simplification

          const SizedBox(height: 16),

          // Preview area
          Expanded(child: _buildPreview()),
        ],
      ),
    );
  }

  Widget _buildPreview() {
    // No file uploaded
    if (widget.document.fileUrl == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.cloud_off, size: 90, color: Colors.grey.shade300),
            const SizedBox(height: 14),
            const Text('Belum ada file yang diupload', style: TextStyle(color: Colors.grey, fontSize: 18, fontWeight: FontWeight.w500)),
            const SizedBox(height: 6),
            const Text('Upload file melalui halaman Upload untuk preview', style: TextStyle(color: Colors.grey, fontSize: 14)),
          ],
        ),
      );
    }

    // Preview by type
    switch (widget.document.type) {
      case 'pdf':
        return _buildPdfPreview();
      case 'image':
        return _buildImagePreview();
      case 'word':
        return _buildWordPreview();
      default:
        return _buildGenericPreview();
    }
  }

  // ============ PDF PREVIEW ============
  Widget _buildPdfPreview() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
            ),
            child: Row(
              children: [
                const Icon(Icons.picture_as_pdf, color: Colors.red, size: 20),
                const SizedBox(width: 8),
                const Text('PDF Preview', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                const Spacer(),
                TextButton.icon(
                  icon: const Icon(Icons.open_in_new, size: 16),
                  label: const Text('Buka penuh', style: TextStyle(fontSize: 12)),
                  onPressed: _openInBrowser,
                ),
              ],
            ),
          ),
          Expanded(
            child: kIsWeb
                ? _buildWebIframe(widget.document.fileUrl!)
                : _buildMobileFileView('PDF'),
          ),
        ],
      ),
    );
  }

  // ============ IMAGE PREVIEW ============
  Widget _buildImagePreview() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.image, color: Colors.orange, size: 20),
                  const SizedBox(width: 8),
                  const Text('Image Preview', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  const Spacer(),
                  TextButton.icon(
                    icon: const Icon(Icons.open_in_new, size: 16),
                    label: const Text('Buka penuh', style: TextStyle(fontSize: 12)),
                    onPressed: _openInBrowser,
                  ),
                ],
              ),
            ),
            Expanded(
              child: InteractiveViewer(
                minScale: 0.5,
                maxScale: 4.0,
                child: Center(
                  child: Image.network(
                    widget.document.fileUrl!,
                    fit: BoxFit.contain,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Center(
                        child: CircularProgressIndicator(
                          value: loadingProgress.expectedTotalBytes != null
                              ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                              : null,
                        ),
                      );
                    },
                    errorBuilder: (context, error, stackTrace) => const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.broken_image, size: 50, color: Colors.grey),
                        SizedBox(height: 10),
                        Text('Gagal memuat gambar', style: TextStyle(color: Colors.grey)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============ WORD PREVIEW ============
  Widget _buildWordPreview() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.description, size: 70, color: Colors.blue.shade200),
          const SizedBox(height: 16),
          const Text('Dokumen Word', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          const Text('Preview tidak tersedia untuk file Word.\nKlik tombol dibawah untuk membuka file.',
              textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontSize: 13)),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            icon: const Icon(Icons.download),
            label: const Text('Buka / Download File'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
            ),
            onPressed: _openInBrowser,
          ),
        ],
      ),
    );
  }

  // ============ GENERIC PREVIEW ============
  Widget _buildGenericPreview() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.insert_drive_file, size: 70, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          const Text('Preview tidak tersedia', style: TextStyle(color: Colors.grey, fontSize: 15)),
          const SizedBox(height: 20),
          if (widget.document.fileUrl != null)
            ElevatedButton.icon(
              icon: const Icon(Icons.open_in_new),
              label: const Text('Buka File'),
              style: ElevatedButton.styleFrom(
                backgroundColor: widget.categoryColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: _openInBrowser,
            ),
        ],
      ),
    );
  }

  // ============ WEB: iframe preview ============
  Widget _buildWebIframe(String url) {
    // Use HtmlElementView for web
    final viewId = 'pdf-viewer-${widget.document.id ?? url.hashCode}';
    // ignore: undefined_prefixed_name, avoid_web_libraries_in_flutter
    return HtmlElementView(viewType: viewId);
  }

  // ============ MOBILE: fallback ============
  Widget _buildMobileFileView(String type) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.phone_android, size: 60, color: Colors.grey.shade300),
          const SizedBox(height: 14),
          Text('Preview $type di perangkat mobile', style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.w500)),
          const SizedBox(height: 6),
          const Text('Klik tombol dibawah untuk membuka', style: TextStyle(color: Colors.grey, fontSize: 12)),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            icon: const Icon(Icons.open_in_new),
            label: const Text('Buka File'),
            style: ElevatedButton.styleFrom(
              backgroundColor: widget.categoryColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            onPressed: _openInBrowser,
          ),
        ],
      ),
    );
  }

  Widget _buildTag(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
      child: Text(label, style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.bold)),
    );
  }

  Future<void> _openInBrowser() async {
    final urlString = widget.document.fileUrl;
    if (urlString == null) return;

    final url = Uri.parse(urlString);
    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Tidak dapat membuka link ini')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Terjadi kesalahan: $e')),
        );
      }
    }
  }

  // Approval and AI methods removed


  Future<void> _saveChanges() async {
    try {
      await SupabaseService.updateDocument(
        documentId: widget.document.id!,
        name: _nameController.text.trim(),
        type: widget.document.type,
        status: _currentStatus,
      );
      if (mounted) {
        setState(() => _isEditing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Dokumen berhasil diupdate'), backgroundColor: Colors.green, behavior: SnackBarBehavior.floating),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal update: $e'), backgroundColor: Colors.red, behavior: SnackBarBehavior.floating),
        );
      }
    }
  }

  Future<void> _verifyLabel(String label) async {
    try {
      final result = await SupabaseService.verifyAiLabel(widget.document.id!, label);
      result.when(
        success: (_) {
          if (mounted) {
            setState(() {
              _isAiVerified = true;
              _aiGroundTruth = label;
            });
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    const Icon(Icons.check_circle, color: Colors.white),
                    const SizedBox(width: 8),
                    Text('Label "$label" Terverifikasi!'),
                  ],
                ),
                backgroundColor: Colors.blue.shade700,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        },
        failure: (error) {
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal verifikasi: ${error.message}')));
        },
      );
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Terjadi kesalahan: $e')));
    }
  }

  void _showLabelCorrectionDialog() {
    String selectedLabel = widget.document.type.toUpperCase();
    final labels = ["PDF", "IMAGE", "WORD", "EXCEL", "OTHER"];
    final uniqueLabels = labels.toSet().toList()..sort();
    
    AppDialog.show(
      context: context,
      title: 'Koreksi Label AI',
      accentColor: Colors.blue,
      icon: Icon(Icons.edit_note, color: Colors.blue.shade700, size: 32),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Pilih Label yang Benar:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.grey)),
          const SizedBox(height: 12),
          StatefulBuilder(
            builder: (context, setDialogState) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: selectedLabel,
                    isExpanded: true,
                    items: uniqueLabels.map((l) => DropdownMenuItem(value: l, child: Text(l))).toList(),
                    onChanged: (val) {
                      if (val != null) setDialogState(() => selectedLabel = val);
                    },
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 8),
          const Text(
            "*Koreksi Anda akan menjadi data 'Ground Truth' untuk melatih AI versi berikutnya.",
            style: TextStyle(fontSize: 10, color: Colors.grey, fontStyle: FontStyle.italic),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Batal', style: TextStyle(color: Colors.grey.shade600)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blue.shade700,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          onPressed: () {
            Navigator.pop(context);
            _verifyLabel(selectedLabel);
          },
          child: const Text("Simpan Koreksi"),
        ),
      ],
    );
  }
}
