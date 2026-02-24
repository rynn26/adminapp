import '../models/document_category.dart';

/// Data dokumen sesuai diagram organisasi (4-Level Hierarchy)
/// PT Tejacipta Rekasarana / CV Karya Cipta Gemilang
///
/// Hierarki: MainCategory → SubCategory → DocumentType → DocumentItem (files)
///
/// File ini digunakan sebagai fallback/referensi statis.
/// Data utama diambil dari Supabase.

class DocumentData {
  static final List<MainCategory> categories = [
    // ========== 1. DOKUMEN PERENCANAAN ==========
    MainCategory(
      name: 'Dokumen Perencanaan',
      description: 'Proposal teknis & laporan perencanaan',
      iconName: 'engineering',
      color: '2F5FD0',
      subCategories: [
        SubCategory(
          name: 'Proposal Teknis Perencanaan',
          icon: 'assignment',
          documentTypes: [
            DocumentType(name: 'Tender', description: 'Dokumen penawaran untuk proyek tender pemerintah/swasta'),
            DocumentType(name: 'Non Tender', description: 'Dokumen penawaran untuk proyek penunjukan langsung'),
          ],
        ),
        SubCategory(
          name: 'Laporan Perencanaan',
          icon: 'summarize',
          documentTypes: [
            DocumentType(name: 'Gambar DED', description: 'Detail Engineering Design — gambar teknis konstruksi detail'),
            DocumentType(name: 'RAB', description: 'Rencana Anggaran Biaya — estimasi biaya proyek'),
            DocumentType(name: 'Spektek', description: 'Spesifikasi Teknis — standar material & metode pelaksanaan'),
            DocumentType(name: 'Laporan Pendahuluan', description: 'Laporan awal berisi rencana kerja & metodologi'),
            DocumentType(name: 'Laporan Antara', description: 'Laporan progres tengah pelaksanaan perencanaan'),
          ],
        ),
      ],
    ),

    // ========== 2. DOKUMEN PENGAWASAN ==========
    MainCategory(
      name: 'Dokumen Pengawasan',
      description: 'Proposal teknis & laporan pengawasan',
      iconName: 'visibility',
      color: '4CAF50',
      subCategories: [
        SubCategory(
          name: 'Proposal Teknis Pengawasan',
          icon: 'assignment',
          documentTypes: [
            DocumentType(name: 'Tender', description: 'Dokumen penawaran pengawasan untuk proyek tender'),
            DocumentType(name: 'Non Tender', description: 'Dokumen penawaran pengawasan untuk penunjukan langsung'),
          ],
        ),
        SubCategory(
          name: 'Laporan Pengawasan',
          icon: 'summarize',
          documentTypes: [
            DocumentType(name: 'Laporan Progres', description: 'Laporan mingguan/bulanan progres pengawasan proyek'),
            DocumentType(name: 'Dokumentasi', description: 'Foto & video dokumentasi pelaksanaan proyek di lapangan'),
            DocumentType(name: 'Time Schedule', description: 'Jadwal pelaksanaan & kurva-S proyek'),
          ],
        ),
      ],
    ),

    // ========== 3. DOKUMEN ADMINISTRASI ==========
    MainCategory(
      name: 'Dokumen Administrasi',
      description: 'Administrasi, keuangan & perpajakan',
      iconName: 'admin_panel_settings',
      color: 'FF9800',
      subCategories: [
        SubCategory(
          name: 'Administrasi Perusahaan',
          icon: 'business',
          documentTypes: [
            DocumentType(name: 'Surat Keluar', description: 'Arsip surat resmi yang dikirim perusahaan'),
            DocumentType(name: 'Surat Masuk', description: 'Arsip surat resmi yang diterima perusahaan'),
            DocumentType(name: 'Legalitas', description: 'Akta perusahaan, SIUP, TDP, NIB, dan izin usaha lainnya'),
            DocumentType(name: 'Daftar Pengalaman', description: 'Portofolio proyek yang pernah dikerjakan perusahaan'),
            DocumentType(name: 'Daftar / Profil Personil', description: 'Data tenaga ahli, CV, dan sertifikat kompetensi'),
            DocumentType(name: 'Daftar Peralatan', description: 'Inventaris peralatan kerja & kalibrasi'),
          ],
        ),
        SubCategory(
          name: 'Laporan Keuangan',
          icon: 'account_balance',
          documentTypes: [
            DocumentType(name: 'Referensi Bank', description: 'Surat referensi dari bank mitra perusahaan'),
            DocumentType(name: 'Rekening Koran', description: 'Mutasi rekening bank perusahaan (3 bulan terakhir)'),
            DocumentType(name: 'Berita Acara Termyn', description: 'BA pembayaran termyn proyek & invoice'),
            DocumentType(name: 'Laporan Omset', description: 'Rekapitulasi omset tahunan perusahaan'),
          ],
        ),
        SubCategory(
          name: 'Laporan Perpajakan',
          icon: 'receipt_long',
          documentTypes: [
            DocumentType(name: 'E-Faktur', description: 'Faktur pajak elektronik untuk transaksi kena pajak'),
            DocumentType(name: 'Laporan SPT Perusahaan', description: 'Surat Pemberitahuan Tahunan pajak badan'),
            DocumentType(name: 'Laporan PPN-PPH Bulanan', description: 'Laporan pajak PPN & PPh bulanan perusahaan'),
            DocumentType(name: 'Pajak Personil', description: 'PPh 21 karyawan & bukti potong tahunan'),
          ],
        ),
      ],
    ),

    // ========== 4. PROFIL PERUSAHAAN ==========
    MainCategory(
      name: 'Profil Perusahaan',
      description: 'Legalitas, pengalaman & hasil karya',
      iconName: 'business_center',
      color: '9C27B0',
      subCategories: [
        SubCategory(
          name: 'Profil Perusahaan',
          icon: 'corporate_fare',
          documentTypes: [
            DocumentType(name: 'Legalitas', description: 'Dokumen legalitas perusahaan (akta, SIUP, NIB)'),
            DocumentType(name: 'Daftar Pengalaman', description: 'Portfolio proyek & kontrak kerja perusahaan'),
            DocumentType(name: 'Scan Gambar Hasil Karya Perusahaan', description: 'Foto & scan hasil pekerjaan proyek-proyek perusahaan'),
          ],
        ),
      ],
    ),
  ];

  /// Get all category names for dropdowns
  static List<String> get categoryNames =>
      categories.map((c) => c.name).toList();

  /// Get sub-categories for a main category
  static List<SubCategory> getSubCategories(String mainCategoryName) {
    final cat = categories.firstWhere(
      (c) => c.name == mainCategoryName,
      orElse: () => categories.first,
    );
    return cat.subCategories;
  }

  /// Get document types for a sub-category within a main category
  static List<DocumentType> getDocumentTypes(
      String mainCategoryName, String subCategoryName) {
    final subs = getSubCategories(mainCategoryName);
    final sub = subs.firstWhere(
      (s) => s.name == subCategoryName,
      orElse: () => subs.first,
    );
    return sub.documentTypes;
  }
}
