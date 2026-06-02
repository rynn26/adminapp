import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:file_picker/file_picker.dart';
import '../models/document_category.dart';
import '../services/system/export_service.dart';
import 'package:adminapp/services/remote/supabase_service.dart';
import '../core/widgets/app_dialogs.dart';

class DocDetailPage extends StatefulWidget {
  final Map<String, dynamic> document;

  const DocDetailPage({super.key, required this.document});

  @override
  State<DocDetailPage> createState() => _DocDetailPageState();
}

class _DocDetailPageState extends State<DocDetailPage> {
  List<DocumentVersion> _versions = [];
  bool _isLoadingVersions = true;
  bool _isUploadingVersion = false;

  @override
  void initState() {
    super.initState();
    _loadVersions();
  }

  Future<void> _loadVersions() async {
    final docId = widget.document['id'];
    if (docId != null) {
      try {
        final versions = await SupabaseService.getVersions(docId);
        if (mounted) {
          setState(() {
            _versions = versions;
            _isLoadingVersions = false;
          });
        }
      } catch (e) {
        if (mounted) setState(() => _isLoadingVersions = false);
      }
    } else {
      setState(() => _isLoadingVersions = false);
    }
  }

  Future<void> _uploadNewVersion() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'xlsx', 'xls', 'docx', 'doc', 'png', 'jpg', 'jpeg'],
        withData: true,
      );

      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        if (file.bytes == null) return;

        setState(() => _isUploadingVersion = true);

        await SupabaseService.addDocumentVersion(
          documentId: widget.document['id'],
          fileBytes: file.bytes!,
          fileName: file.name,
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Versi baru berhasil diupload!")),
          );
          _loadVersions(); // Reload list
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Gagal upload: $e"), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploadingVersion = false);
    }
  }

  Future<void> _restoreVersion(DocumentVersion version) async {
    final confirmed = await AppDialog.showConfirm(
      context: context,
      title: 'Restore Versi?',
      message: 'Kamu akan mengembalikan dokumen utama ke file dari Versi ${version.versionNumber}.',
      confirmLabel: 'Ya, Restore',
      icon: const Icon(Icons.restore_page_rounded, color: Colors.orange, size: 32),
    );

    if (confirmed == true && version.fileUrl != null) {
      try {
        await SupabaseService.restoreVersion(
          widget.document['id'],
          version.id,
          version.fileUrl!,
          version.versionNumber,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Berhasil restore ke v${version.versionNumber}")),
          );
          // Optionally refresh main doc info, but here we just show success
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
             SnackBar(content: Text("Gagal restore: $e"), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    IconData fileIcon;
    Color iconColor;

    switch (widget.document["type"]) {
      case "pdf":
        fileIcon = Icons.picture_as_pdf;
        iconColor = Colors.red;
        break;
      case "word":
        fileIcon = Icons.description;
        iconColor = Colors.blue;
        break;
      case "excel":
        fileIcon = Icons.table_chart;
        iconColor = Colors.green;
        break;
      case "image":
        fileIcon = Icons.image;
        iconColor = Colors.orange;
        break;
      default:
        fileIcon = Icons.insert_drive_file;
        iconColor = Colors.grey;
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2F5FD0),
        title: const Text("Detail Dokumen",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
           IconButton(
             icon: const Icon(Icons.history),
             tooltip: "Refresh History",
             onPressed: _loadVersions,
           )
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Main File Icon
              Center(
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Icon(fileIcon, size: 60, color: iconColor),
                ),
              ),
        
              const SizedBox(height: 30),
        
              Text(
                widget.document["name"] ?? "",
                style: const TextStyle(
                    fontSize: 20, fontWeight: FontWeight.bold),
              ),
        
              const SizedBox(height: 20),
        
              _buildInfoRow("Kategori", widget.document["category"] ?? "-"),
              _buildInfoRow("Tanggal Upload", widget.document["date"] ?? "-"),
              _buildInfoRow("Status", widget.document["status"] ?? "-"),
              _buildInfoRow("Tipe", (widget.document["type"] ?? "-").toString().toUpperCase()),
        
              const SizedBox(height: 30),
        
              // Buttons Row
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.download),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2F5FD0),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: () async {
                        final urlString = widget.document["file_url"];
                        if (urlString == null) return;
                        final url = Uri.parse(urlString);
                        if (await canLaunchUrl(url)) {
                          await launchUrl(url, mode: LaunchMode.externalApplication);
                        }
                      },
                      label: const Text("Download"),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: _isUploadingVersion 
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) 
                        : const Icon(Icons.upload_file),
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: _isUploadingVersion ? null : _uploadNewVersion,
                      label: const Text("New Version"),
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 12),
              
              const Text("Export", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 8),
              
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.picture_as_pdf, color: Colors.red, size: 20),
                      label: const Text("PDF"),
                      onPressed: () {
                         DocumentItem item = DocumentItem.fromJson(widget.document);
                         ExportService.exportToPdf(
                            title: widget.document["name"] ?? "Dokumen",
                            subTitle: widget.document["category"] ?? "",
                            documents: [item],
                         );
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.table_chart, color: Colors.green, size: 20),
                      label: const Text("Excel"),
                      onPressed: () {
                         DocumentItem item = DocumentItem.fromJson(widget.document);
                         ExportService.exportToExcel(
                            title: widget.document["name"] ?? "Dokumen",
                            subTitle: widget.document["category"] ?? "",
                            documents: [item],
                         );
                      },
                    ),
                  ),
                ],
              ),
        
              const SizedBox(height: 30),
              
              // Version History Section
              const Text("Riwayat Versi", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              const SizedBox(height: 10),
        
              if (_isLoadingVersions)
                const Center(child: Padding(padding: EdgeInsets.all(20.0), child: CircularProgressIndicator()))
              else if (_versions.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(12.0),
                  child: Text("Belum ada riwayat versi.", style: TextStyle(color: Colors.grey)),
                )
              else
                ListView.separated(
                  physics: const NeverScrollableScrollPhysics(),
                  shrinkWrap: true,
                  itemCount: _versions.length,
                  separatorBuilder: (context, index) => const Divider(),
                  itemBuilder: (context, index) {
                    final ver = _versions[index];
                    final isLatest = index == 0;
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: isLatest ? Colors.green.withValues(alpha: 0.1) : Colors.grey.withValues(alpha: 0.1),
                        child: Text("v${ver.versionNumber}", 
                          style: TextStyle(
                            color: isLatest ? Colors.green : Colors.grey, 
                            fontWeight: FontWeight.bold
                          )
                        ),
                      ),
                      title: Text(ver.createdAt),
                      subtitle: Text(ver.uploadedBy != null ? "Oleh: ${ver.uploadedBy}" : "Upload manual"),
                      trailing: Row(
                         mainAxisSize: MainAxisSize.min,
                         children: [
                            IconButton(
                              icon: const Icon(Icons.download, color: Colors.blue),
                              tooltip: "Download versi ini",
                              onPressed: () async {
                                if (ver.fileUrl != null) {
                                  launchUrl(Uri.parse(ver.fileUrl!), mode: LaunchMode.externalApplication);
                                }
                              },
                            ),
                            if (!isLatest)
                              IconButton(
                                icon: const Icon(Icons.restore, color: Colors.orange),
                                tooltip: "Restore ke versi ini",
                                onPressed: () => _restoreVersion(ver),
                              ),
                         ],
                      ),
                    );
                  },
                ),
              
              const SizedBox(height: 50),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(color: Colors.grey, fontSize: 14),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
