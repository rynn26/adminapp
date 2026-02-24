import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../services/remote/supabase_service.dart';

class UploadPage extends StatefulWidget {
  const UploadPage({super.key});

  @override
  State<UploadPage> createState() => _UploadPageState();
}

class _UploadPageState extends State<UploadPage> {
  final _formKey = GlobalKey<FormState>();
  final _docNameController = TextEditingController();

  bool _isLoading = true;
  bool _isUploading = false;
  List<PlatformFile> _pickedFiles = [];

  // Data dari Supabase
  List<Map<String, dynamic>> _mainCategories = [];
  List<Map<String, dynamic>> _subCategories = [];

  String? _selectedMainCategoryId;
  String? _selectedSubCategoryId;
  String? _selectedDocumentTypeId;
  String _selectedType = 'pdf';
  
  // Department selection for Admins
  String? _selectedDepartment;
  final List<String> _departments = [
    'HR', 'Finance', 'IT', 'Legal', 'Operations', 'Executive'
  ];

  DateTime? _expiryDate;
  final _descriptionController = TextEditingController();

  Future<void> _pickExpiryDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 30)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
    );
    if (picked != null) {
      setState(() => _expiryDate = picked);
    }
  }

  @override
  void dispose() {
    _docNameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final categories = await SupabaseService.getCategories();
      setState(() {
        _mainCategories = categories
            .map((c) => {'id': c.id, 'name': c.name})
            .toList();
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _loadSubCategories(String mainCategoryId) async {
    try {
      final subs = await SupabaseService.getSubCategories(mainCategoryId);
      setState(() {
        _subCategories = subs
            .map((s) => {'id': s.id, 'name': s.name})
            .toList();
      });
    } catch (_) {}
  }

  List<Map<String, dynamic>> _documentTypes = [];

  Future<void> _loadDocumentTypes(String subCategoryId) async {
    try {
      final types = await SupabaseService.getDocumentTypes(subCategoryId);
      setState(() {
        _documentTypes = types
            .map((t) => {'id': t.id, 'name': t.name})
            .toList();
      });
    } catch (_) {}
  }

  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'xlsx', 'xls', 'docx', 'doc', 'png', 'jpg', 'jpeg'],
        withData: true,
        allowMultiple: true,
      );

      if (result != null && result.files.isNotEmpty) {
        setState(() {
          _pickedFiles = result.files;
          // Auto fill name if empty
          if (_docNameController.text.isEmpty) {
            if (_pickedFiles.length == 1) {
              _docNameController.text = _pickedFiles.first.name.split('.').first;
            } else {
              _docNameController.text = "Batch Upload - ${_pickedFiles.length} file";
            }
          }
          
          // Auto select type based on first file
          final ext = _pickedFiles.first.extension?.toLowerCase();
          if (ext == 'pdf') {
            _selectedType = 'pdf';
          } else if (['xlsx', 'xls'].contains(ext)) {
            _selectedType = 'excel';
          } else if (['docx', 'doc'].contains(ext)) {
            _selectedType = 'word';
          } else if (['png', 'jpg', 'jpeg'].contains(ext)) {
            _selectedType = 'image';
          }
        });
      }
    } catch (e) {
      _showError('Gagal memilih file: $e');
    }
  }

  Future<void> _handleUpload() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    if (_pickedFiles.isEmpty) {
      _showError('Pilih file yang akan diupload');
      return;
    }

    setState(() => _isUploading = true);

    int successCount = 0;
    try {
      for (int i = 0; i < _pickedFiles.length; i++) {
        final file = _pickedFiles[i];
        if (file.bytes == null) continue;

        String docName = _docNameController.text.trim();
        if (_pickedFiles.length > 1) {
          docName = "$docName ($i)";
        }

        await SupabaseService.addDocument(
          documentTypeId: _selectedDocumentTypeId!,
          subCategoryId: _selectedSubCategoryId,
          name: docName,
          type: _selectedType,
          description: _descriptionController.text.trim(),
          fileBytes: file.bytes,
          fileName: file.name,
          department: _selectedDepartment,
          expiryDate: _expiryDate,
        );
        successCount++;
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("$successCount dokumen berhasil diupload!"),
            backgroundColor: Colors.green,
          ),
        );
        _docNameController.clear();
        _descriptionController.clear();
        setState(() {
          _selectedMainCategoryId = null;
          _selectedSubCategoryId = null;
          _selectedDocumentTypeId = null;
          _subCategories = [];
          _documentTypes = [];
          _pickedFiles = [];
          _selectedType = 'pdf';
          _expiryDate = null;
        });
      }
    } catch (e) {
      if (mounted) {
        _showError('Upload bermasalah setelah $successCount file: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isUploading = false);
      }
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red, behavior: SnackBarBehavior.floating),
    );
  }



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2F5FD0),
        elevation: 0,
        title: const Text("Upload Dokumen", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2F5FD0).withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.cloud_upload, color: Color(0xFF2F5FD0)),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              "Upload dokumen ke database Supabase",
                              style: TextStyle(color: Color(0xFF2F5FD0), fontSize: 12, fontWeight: FontWeight.w500),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    const Text("Kategori Dokumen", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),

                    _buildInputContainer(
                      child: DropdownButtonFormField<String>(
                        decoration: const InputDecoration(
                          labelText: 'Kategori Utama',
                          prefixIcon: Icon(Icons.category_outlined, color: Color(0xFF2F5FD0)),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(vertical: 15),
                        ),
                        value: _selectedMainCategoryId,
                        items: _mainCategories
                            .map((c) => DropdownMenuItem(value: c['id'] as String?, child: Text(c['name'] ?? '', style: const TextStyle(fontSize: 14))))
                            .toList(),
                        onChanged: (value) {
                          setState(() {
                            _selectedMainCategoryId = value;
                            _selectedSubCategoryId = null;
                            _selectedDocumentTypeId = null;
                            _subCategories = [];
                            _documentTypes = [];
                          });
                          if (value != null) {
                            _loadSubCategories(value);
                          }
                        },
                        validator: (v) => v == null ? 'Pilih kategori utama' : null,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Sub-Kategori
                    _buildInputContainer(
                      child: DropdownButtonFormField<String>(
                        decoration: const InputDecoration(
                          labelText: 'Sub-Kategori',
                          prefixIcon: Icon(Icons.subdirectory_arrow_right, color: Color(0xFF2F5FD0)),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(vertical: 15),
                        ),
                        value: _selectedSubCategoryId,
                        items: _subCategories
                            .map((s) => DropdownMenuItem(value: s['id'] as String?, child: Text(s['name'] ?? '', style: const TextStyle(fontSize: 14))))
                            .toList(),
                        onChanged: _selectedMainCategoryId == null ? null : (value) {
                          setState(() {
                            _selectedSubCategoryId = value;
                            _selectedDocumentTypeId = null;
                            _documentTypes = [];
                          });
                          if (value != null) {
                            _loadDocumentTypes(value);
                          }
                        },
                        validator: (v) => v == null ? 'Pilih sub-kategori' : null,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Tipe Dokumen (Level 4)
                    _buildInputContainer(
                      child: DropdownButtonFormField<String>(
                        decoration: const InputDecoration(
                          labelText: 'Tipe Dokumen',
                          prefixIcon: Icon(Icons.description_outlined, color: Color(0xFF2F5FD0)),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(vertical: 15),
                        ),
                        value: _selectedDocumentTypeId,
                        items: _documentTypes
                            .map((t) => DropdownMenuItem(value: t['id'] as String?, child: Text(t['name'] ?? '', style: const TextStyle(fontSize: 14))))
                            .toList(),
                        onChanged: _selectedSubCategoryId == null ? null : (value) {
                          setState(() => _selectedDocumentTypeId = value);
                        },
                        validator: (v) => v == null ? 'Pilih tipe dokumen' : null,
                      ),
                    ),
                    const SizedBox(height: 24),

                    const Text("Detail Dokumen", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),

                    // Nama dokumen
                    _buildInputContainer(
                      child: TextFormField(
                        controller: _docNameController,
                        decoration: const InputDecoration(
                          labelText: 'Nama Dokumen',
                          hintText: 'Masukkan nama dokumen...',
                          prefixIcon: Icon(Icons.edit_document, color: Color(0xFF2F5FD0)),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(vertical: 15),
                        ),
                        validator: (v) => (v == null || v.isEmpty) ? 'Nama dokumen wajib diisi' : null,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Deskripsi dokumen
                    _buildInputContainer(
                      child: TextFormField(
                        controller: _descriptionController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Deskripsi (Opsional)',
                          hintText: 'Tambahkan deskripsi dokumen...',
                          prefixIcon: Icon(Icons.notes, color: Color(0xFF2F5FD0)),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(vertical: 15),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Tipe file
                    _buildInputContainer(
                      child: DropdownButtonFormField<String>(
                        decoration: const InputDecoration(
                          labelText: 'Tipe File',
                          prefixIcon: Icon(Icons.insert_drive_file, color: Color(0xFF2F5FD0)),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(vertical: 15),
                        ),
                        initialValue: _selectedType,
                        items: const [
                          DropdownMenuItem(value: 'pdf', child: Text('PDF')),
                          DropdownMenuItem(value: 'excel', child: Text('Excel')),
                          DropdownMenuItem(value: 'word', child: Text('Word')),
                          DropdownMenuItem(value: 'image', child: Text('Image')),
                        ],
                        onChanged: (v) => setState(() => _selectedType = v ?? 'pdf'),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Expiry Date Picker
                    const Text("Masa Berlaku (Opsional)", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    _buildInputContainer(
                      child: InkWell(
                        onTap: _pickExpiryDate,
                        child: Padding(
                           padding: const EdgeInsets.symmetric(vertical: 15),
                           child: Row(
                             children: [
                               const Icon(Icons.calendar_today, color: Color(0xFF2F5FD0)),
                               const SizedBox(width: 12),
                               Text(
                                 _expiryDate != null 
                                   ? "Kadaluarsa: ${_expiryDate!.toLocal().toString().split(' ')[0]}" 
                                   : "Pilih Tanggal Kadaluarsa",
                                 style: TextStyle(
                                   color: _expiryDate != null ? Colors.black87 : Colors.grey[600],
                                   fontSize: 14,
                                 ),
                               ),
                             ],
                           ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Department Dropdown (Only for Super Admin)
                    if (SupabaseService.currentUserProfile?.isSuperAdmin ?? false) ...[
                      const Text("Departemen (Admin Only)", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      _buildInputContainer(
                        child: DropdownButtonFormField<String>(
                          decoration: const InputDecoration(
                            labelText: 'Pilih Departemen',
                            prefixIcon: Icon(Icons.business, color: Color(0xFF2F5FD0)),
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(vertical: 15),
                          ),
                          value: _selectedDepartment,
                          items: _departments.map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
                          onChanged: (v) => setState(() => _selectedDepartment = v),
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],

                    // Upload area
                    const Text("Lampiran File", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),

                    InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: _pickFile,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 30),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: _pickedFiles.isNotEmpty 
                              ? Colors.green.withValues(alpha: 0.5) 
                              : const Color(0xFF2F5FD0).withValues(alpha: 0.3), 
                            width: 2
                          ),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              _pickedFiles.isNotEmpty ? Icons.check_circle : Icons.cloud_upload_outlined, 
                              size: 44, 
                              color: _pickedFiles.isNotEmpty ? Colors.green : const Color(0xFF2F5FD0).withValues(alpha: 0.6)
                            ),
                            const SizedBox(height: 10),
                            Text(
                              _pickedFiles.isNotEmpty 
                                ? "${_pickedFiles.length} file terpilih" 
                                : "Ketuk untuk memilih file", 
                              style: TextStyle(
                                color: _pickedFiles.isNotEmpty ? Colors.black87 : Colors.grey, 
                                fontSize: 14, 
                                fontWeight: FontWeight.w600
                              ),
                              textAlign: TextAlign.center,
                            ),
                            if (_pickedFiles.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                                child: Column(
                                  children: [
                                    ..._pickedFiles.take(3).map((f) => Text(
                                      f.name,
                                      style: const TextStyle(color: Colors.grey, fontSize: 11),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    )),
                                    if (_pickedFiles.length > 3)
                                      Text(
                                        "... dan ${_pickedFiles.length - 3} lainnya",
                                        style: const TextStyle(color: Colors.grey, fontSize: 11),
                                      ),
                                  ],
                                ),
                              ),
                            const SizedBox(height: 5),
                            if (_pickedFiles.isEmpty)
                              const Text("Bisa pilih banyak file sekaligus", style: TextStyle(color: Colors.grey, fontSize: 11)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 30),

                    // Tombol upload
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: _isUploading ? null : _handleUpload,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2F5FD0),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          elevation: 0,
                        ),
                        child: _isUploading
                            ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                            : const Text("Upload Sekarang", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(height: 100),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildInputContainer({required Widget child}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      decoration: BoxDecoration(
        color: Colors.white, borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: child,
    );
  }
}