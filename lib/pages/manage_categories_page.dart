import 'package:flutter/material.dart';
import '../models/document_category.dart';
import 'package:adminapp/services/remote/supabase_service.dart';

class ManageCategoriesPage extends StatefulWidget {
  const ManageCategoriesPage({super.key});

  @override
  State<ManageCategoriesPage> createState() => _ManageCategoriesPageState();
}

class _ManageCategoriesPageState extends State<ManageCategoriesPage> {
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
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2F5FD0),
        elevation: 0,
        centerTitle: true,
        title: const Text("Kelola Kategori", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _refresh),
        ],
      ),
      body: FutureBuilder<List<MainCategory>>(
        future: _categoriesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final categories = snapshot.data ?? [];
          if (categories.isEmpty) {
            return const Center(child: Text('Tidak ada kategori'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: categories.length,
            itemBuilder: (context, index) => _buildCategorySection(categories[index]),
          );
        },
      ),
    );
  }

  Widget _buildCategorySection(MainCategory category) {
    final color = Color(int.parse('0xFF${category.color}'));

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Category header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.05),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.folder, color: color, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(category.name, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: color)),
                ),
                // Add sub-category button
                IconButton(
                  icon: Icon(Icons.add_circle_outline, color: color, size: 22),
                  tooltip: 'Tambah Sub-Kategori',
                  onPressed: () => _showAddSubCategoryDialog(category),
                ),
              ],
            ),
          ),

          // Sub-categories list
          if (category.subCategories.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              child: const Center(child: Text('Belum ada sub-kategori', style: TextStyle(color: Colors.grey, fontSize: 13))),
            )
          else
            ...category.subCategories.map((sub) => _buildSubCategoryTile(sub, color)),
        ],
      ),
    );
  }

  Widget _buildSubCategoryTile(SubCategory sub, Color color) {
    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.grey.shade100)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(Icons.subdirectory_arrow_right, color: color, size: 18),
        ),
        title: Text(sub.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
        subtitle: Text('${sub.documentTypes.length} tipe dokumen', style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
        trailing: IconButton(
          icon: const Icon(Icons.edit_outlined, size: 18, color: Colors.grey),
          onPressed: () => _showEditSubCategoryDialog(sub),
        ),
      ),
    );
  }

  void _showAddSubCategoryDialog(MainCategory category) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Tambah Sub-Kategori', style: TextStyle(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Kategori: ${category.name}', style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'Nama Sub-Kategori',
                hintText: 'Contoh: Surat Izin, Laporan Keuangan...',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                filled: true,
                fillColor: Colors.grey.shade50,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              final name = controller.text.trim();
              if (name.isEmpty) return;
              Navigator.pop(context);

              try {
                await SupabaseService.addSubCategory(mainCategoryId: category.id!, name: name);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Sub-kategori "$name" berhasil ditambahkan!'), backgroundColor: const Color(0xFF43A047)),
                  );
                }
                _refresh();
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Gagal: $e'), backgroundColor: Colors.red),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2F5FD0),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Tambah'),
          ),
        ],
      ),
    );
  }

  void _showEditSubCategoryDialog(SubCategory sub) {
    final controller = TextEditingController(text: sub.name);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Edit Sub-Kategori', style: TextStyle(fontWeight: FontWeight.bold)),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
            labelText: 'Nama Sub-Kategori',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            filled: true,
            fillColor: Colors.grey.shade50,
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              final name = controller.text.trim();
              if (name.isEmpty || name == sub.name) {
                Navigator.pop(context);
                return;
              }
              Navigator.pop(context);

              try {
                await SupabaseService.updateSubCategory(subCategoryId: sub.id!, name: name);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Sub-kategori diubah menjadi "$name"'), backgroundColor: const Color(0xFF43A047)),
                  );
                }
                _refresh();
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Gagal: $e'), backgroundColor: Colors.red),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2F5FD0),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }
}
