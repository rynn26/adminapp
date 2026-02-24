-- =====================================================
-- PT TEJACIPTA REKASARANA — Document Management System
-- Supabase Schema + Seed Data (4-Level Hierarchy)
-- =====================================================
-- Jalankan SQL ini di Supabase Dashboard → SQL Editor
-- =====================================================

-- Aktifkan extension UUID
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- ============ 1. TABEL MAIN CATEGORIES ============
CREATE TABLE IF NOT EXISTS main_categories (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name TEXT NOT NULL UNIQUE,
  description TEXT NOT NULL DEFAULT '',
  icon_name TEXT NOT NULL DEFAULT 'folder',
  color TEXT NOT NULL DEFAULT '2F5FD0',
  sort_order INT NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ============ 2. TABEL SUB CATEGORIES ============
CREATE TABLE IF NOT EXISTS sub_categories (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  main_category_id UUID NOT NULL REFERENCES main_categories(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  icon TEXT NOT NULL DEFAULT 'folder',
  sort_order INT NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ============ 3. TABEL DOCUMENT TYPES (Level 4) ============
-- "Kotak bawah" di diagram: Tender, RAB, Gambar DED, dll.
-- Setiap document_type bisa berisi banyak file yang diupload.
CREATE TABLE IF NOT EXISTS document_types (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  sub_category_id UUID NOT NULL REFERENCES sub_categories(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  description TEXT NOT NULL DEFAULT '',
  sort_order INT NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ============ 4. TABEL DOCUMENTS (file yang diupload) ============
CREATE TABLE IF NOT EXISTS documents (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  document_type_id UUID REFERENCES document_types(id) ON DELETE CASCADE,
  sub_category_id UUID REFERENCES sub_categories(id) ON DELETE SET NULL,
  name TEXT NOT NULL,
  type TEXT NOT NULL DEFAULT 'pdf',
  status TEXT NOT NULL DEFAULT 'Aktif',
  file_url TEXT,
  description TEXT,
  uploaded_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  uploaded_by UUID REFERENCES auth.users(id),
  rejection_notes TEXT,
  department TEXT,
  expiry_date TIMESTAMPTZ
);

-- ============ MIGRATION (jika tabel documents sudah ada) ============
-- Jalankan ini jika database sudah ada sebelumnya:
-- ALTER TABLE documents ADD COLUMN IF NOT EXISTS document_type_id UUID REFERENCES document_types(id) ON DELETE CASCADE;

-- ============ 5. INDEXES ============
CREATE INDEX IF NOT EXISTS idx_sub_categories_main ON sub_categories(main_category_id);
CREATE INDEX IF NOT EXISTS idx_document_types_sub ON document_types(sub_category_id);
CREATE INDEX IF NOT EXISTS idx_documents_type ON documents(document_type_id);
CREATE INDEX IF NOT EXISTS idx_documents_sub ON documents(sub_category_id);
CREATE INDEX IF NOT EXISTS idx_documents_status ON documents(status);

-- ============ 6. ROW LEVEL SECURITY ============
ALTER TABLE main_categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE sub_categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE document_types ENABLE ROW LEVEL SECURITY;
ALTER TABLE documents ENABLE ROW LEVEL SECURITY;

-- Policy: Semua user yang sudah login bisa baca semua data
CREATE POLICY "Authenticated users can read categories"
  ON main_categories FOR SELECT
  TO authenticated
  USING (true);

CREATE POLICY "Authenticated users can read sub_categories"
  ON sub_categories FOR SELECT
  TO authenticated
  USING (true);

CREATE POLICY "Authenticated users can read document_types"
  ON document_types FOR SELECT
  TO authenticated
  USING (true);

CREATE POLICY "Authenticated users can read documents"
  ON documents FOR SELECT
  TO authenticated
  USING (true);

-- Policy: Semua user yang sudah login bisa insert/update/delete documents
CREATE POLICY "Authenticated users can insert documents"
  ON documents FOR INSERT
  TO authenticated
  WITH CHECK (true);

CREATE POLICY "Authenticated users can update documents"
  ON documents FOR UPDATE
  TO authenticated
  USING (true);

CREATE POLICY "Authenticated users can delete documents"
  ON documents FOR DELETE
  TO authenticated
  USING (true);

-- Admin bisa kelola kategori
CREATE POLICY "Authenticated users can manage categories"
  ON main_categories FOR ALL
  TO authenticated
  USING (true)
  WITH CHECK (true);

CREATE POLICY "Authenticated users can manage sub_categories"
  ON sub_categories FOR ALL
  TO authenticated
  USING (true)
  WITH CHECK (true);

CREATE POLICY "Authenticated users can manage document_types"
  ON document_types FOR ALL
  TO authenticated
  USING (true)
  WITH CHECK (true);

-- ============ 7. STORAGE BUCKET ============
INSERT INTO storage.buckets (id, name, public)
VALUES ('documents', 'documents', true)
ON CONFLICT (id) DO NOTHING;

CREATE POLICY "Authenticated users can upload"
  ON storage.objects FOR INSERT
  TO authenticated
  WITH CHECK (bucket_id = 'documents');

CREATE POLICY "Anyone can read documents"
  ON storage.objects FOR SELECT
  TO public
  USING (bucket_id = 'documents');

CREATE POLICY "Authenticated users can delete own uploads"
  ON storage.objects FOR DELETE
  TO authenticated
  USING (bucket_id = 'documents');

-- =====================================================
-- SEED DATA — sesuai diagram organisasi (4-Level)
-- =====================================================

-- 1. DOKUMEN PERENCANAAN
INSERT INTO main_categories (name, description, icon_name, color, sort_order) VALUES
('Dokumen Perencanaan', 'Proposal teknis & laporan perencanaan', 'engineering', '2F5FD0', 1);

WITH cat AS (SELECT id FROM main_categories WHERE name = 'Dokumen Perencanaan')
INSERT INTO sub_categories (main_category_id, name, icon, sort_order) VALUES
((SELECT id FROM cat), 'Proposal Teknis Perencanaan', 'assignment', 1),
((SELECT id FROM cat), 'Laporan Perencanaan', 'summarize', 2);

-- Document Types: Proposal Teknis Perencanaan
INSERT INTO document_types (id, sub_category_id, name, description, sort_order)
SELECT uuid_generate_v4(), id, 'Tender', 'Dokumen penawaran untuk proyek tender pemerintah/swasta', 1 FROM sub_categories WHERE name = 'Proposal Teknis Perencanaan'
UNION ALL
SELECT uuid_generate_v4(), id, 'Non Tender', 'Dokumen penawaran untuk proyek penunjukan langsung', 2 FROM sub_categories WHERE name = 'Proposal Teknis Perencanaan';

-- Document Types: Laporan Perencanaan
INSERT INTO document_types (id, sub_category_id, name, description, sort_order)
SELECT uuid_generate_v4(), id, 'Gambar DED', 'Detail Engineering Design — gambar teknis konstruksi detail', 1 FROM sub_categories WHERE name = 'Laporan Perencanaan'
UNION ALL
SELECT uuid_generate_v4(), id, 'RAB', 'Rencana Anggaran Biaya — estimasi biaya proyek', 2 FROM sub_categories WHERE name = 'Laporan Perencanaan'
UNION ALL
SELECT uuid_generate_v4(), id, 'Spektek', 'Spesifikasi Teknis — standar material & metode pelaksanaan', 3 FROM sub_categories WHERE name = 'Laporan Perencanaan'
UNION ALL
SELECT uuid_generate_v4(), id, 'Laporan Pendahuluan', 'Laporan awal berisi rencana kerja & metodologi', 4 FROM sub_categories WHERE name = 'Laporan Perencanaan'
UNION ALL
SELECT uuid_generate_v4(), id, 'Laporan Antara', 'Laporan progres tengah pelaksanaan perencanaan', 5 FROM sub_categories WHERE name = 'Laporan Perencanaan';

-- 2. DOKUMEN PENGAWASAN
INSERT INTO main_categories (name, description, icon_name, color, sort_order) VALUES
('Dokumen Pengawasan', 'Proposal teknis & laporan pengawasan', 'visibility', '4CAF50', 2);

WITH cat AS (SELECT id FROM main_categories WHERE name = 'Dokumen Pengawasan')
INSERT INTO sub_categories (main_category_id, name, icon, sort_order) VALUES
((SELECT id FROM cat), 'Proposal Teknis Pengawasan', 'assignment', 1),
((SELECT id FROM cat), 'Laporan Pengawasan', 'summarize', 2);

-- Document Types: Proposal Teknis Pengawasan
INSERT INTO document_types (id, sub_category_id, name, description, sort_order)
SELECT uuid_generate_v4(), id, 'Tender', 'Dokumen penawaran pengawasan untuk proyek tender', 1 FROM sub_categories WHERE name = 'Proposal Teknis Pengawasan'
UNION ALL
SELECT uuid_generate_v4(), id, 'Non Tender', 'Dokumen penawaran pengawasan untuk penunjukan langsung', 2 FROM sub_categories WHERE name = 'Proposal Teknis Pengawasan';

-- Document Types: Laporan Pengawasan
INSERT INTO document_types (id, sub_category_id, name, description, sort_order)
SELECT uuid_generate_v4(), id, 'Laporan Progres', 'Laporan mingguan/bulanan progres pengawasan proyek', 1 FROM sub_categories WHERE name = 'Laporan Pengawasan'
UNION ALL
SELECT uuid_generate_v4(), id, 'Dokumentasi', 'Foto & video dokumentasi pelaksanaan proyek di lapangan', 2 FROM sub_categories WHERE name = 'Laporan Pengawasan'
UNION ALL
SELECT uuid_generate_v4(), id, 'Time Schedule', 'Jadwal pelaksanaan & kurva-S proyek', 3 FROM sub_categories WHERE name = 'Laporan Pengawasan';

-- 3. DOKUMEN ADMINISTRASI
INSERT INTO main_categories (name, description, icon_name, color, sort_order) VALUES
('Dokumen Administrasi', 'Administrasi, keuangan & perpajakan', 'admin_panel_settings', 'FF9800', 3);

WITH cat AS (SELECT id FROM main_categories WHERE name = 'Dokumen Administrasi')
INSERT INTO sub_categories (main_category_id, name, icon, sort_order) VALUES
((SELECT id FROM cat), 'Administrasi Perusahaan', 'business', 1),
((SELECT id FROM cat), 'Laporan Keuangan', 'account_balance', 2),
((SELECT id FROM cat), 'Laporan Perpajakan', 'receipt_long', 3);

-- Document Types: Administrasi Perusahaan
INSERT INTO document_types (id, sub_category_id, name, description, sort_order)
SELECT uuid_generate_v4(), id, 'Surat Keluar', 'Arsip surat resmi yang dikirim perusahaan', 1 FROM sub_categories WHERE name = 'Administrasi Perusahaan'
UNION ALL
SELECT uuid_generate_v4(), id, 'Surat Masuk', 'Arsip surat resmi yang diterima perusahaan', 2 FROM sub_categories WHERE name = 'Administrasi Perusahaan'
UNION ALL
SELECT uuid_generate_v4(), id, 'Legalitas', 'Akta perusahaan, SIUP, TDP, NIB, dan izin usaha lainnya', 3 FROM sub_categories WHERE name = 'Administrasi Perusahaan'
UNION ALL
SELECT uuid_generate_v4(), id, 'Daftar Pengalaman', 'Portofolio proyek yang pernah dikerjakan perusahaan', 4 FROM sub_categories WHERE name = 'Administrasi Perusahaan'
UNION ALL
SELECT uuid_generate_v4(), id, 'Daftar / Profil Personil', 'Data tenaga ahli, CV, dan sertifikat kompetensi', 5 FROM sub_categories WHERE name = 'Administrasi Perusahaan'
UNION ALL
SELECT uuid_generate_v4(), id, 'Daftar Peralatan', 'Inventaris peralatan kerja & kalibrasi', 6 FROM sub_categories WHERE name = 'Administrasi Perusahaan';

-- Document Types: Laporan Keuangan
INSERT INTO document_types (id, sub_category_id, name, description, sort_order)
SELECT uuid_generate_v4(), id, 'Referensi Bank', 'Surat referensi dari bank mitra perusahaan', 1 FROM sub_categories WHERE name = 'Laporan Keuangan'
UNION ALL
SELECT uuid_generate_v4(), id, 'Rekening Koran', 'Mutasi rekening bank perusahaan (3 bulan terakhir)', 2 FROM sub_categories WHERE name = 'Laporan Keuangan'
UNION ALL
SELECT uuid_generate_v4(), id, 'Berita Acara Termyn', 'BA pembayaran termyn proyek & invoice', 3 FROM sub_categories WHERE name = 'Laporan Keuangan'
UNION ALL
SELECT uuid_generate_v4(), id, 'Laporan Omset', 'Rekapitulasi omset tahunan perusahaan', 4 FROM sub_categories WHERE name = 'Laporan Keuangan';

-- Document Types: Laporan Perpajakan
INSERT INTO document_types (id, sub_category_id, name, description, sort_order)
SELECT uuid_generate_v4(), id, 'E-Faktur', 'Faktur pajak elektronik untuk transaksi kena pajak', 1 FROM sub_categories WHERE name = 'Laporan Perpajakan'
UNION ALL
SELECT uuid_generate_v4(), id, 'Laporan SPT Perusahaan', 'Surat Pemberitahuan Tahunan pajak badan', 2 FROM sub_categories WHERE name = 'Laporan Perpajakan'
UNION ALL
SELECT uuid_generate_v4(), id, 'Laporan PPN-PPH Bulanan', 'Laporan pajak PPN & PPh bulanan perusahaan', 3 FROM sub_categories WHERE name = 'Laporan Perpajakan'
UNION ALL
SELECT uuid_generate_v4(), id, 'Pajak Personil', 'PPh 21 karyawan & bukti potong tahunan', 4 FROM sub_categories WHERE name = 'Laporan Perpajakan';

-- 4. PROFIL PERUSAHAAN
INSERT INTO main_categories (name, description, icon_name, color, sort_order) VALUES
('Profil Perusahaan', 'Legalitas, pengalaman & hasil karya', 'business_center', '9C27B0', 4);

WITH cat AS (SELECT id FROM main_categories WHERE name = 'Profil Perusahaan')
INSERT INTO sub_categories (main_category_id, name, icon, sort_order) VALUES
((SELECT id FROM cat), 'Profil Perusahaan', 'corporate_fare', 1);

INSERT INTO document_types (id, sub_category_id, name, description, sort_order)
SELECT uuid_generate_v4(), sc.id, 'Legalitas', 'Dokumen legalitas perusahaan (akta, SIUP, NIB)', 1
FROM sub_categories sc JOIN main_categories mc ON sc.main_category_id = mc.id
WHERE mc.name = 'Profil Perusahaan' AND sc.name = 'Profil Perusahaan'
UNION ALL
SELECT uuid_generate_v4(), sc.id, 'Daftar Pengalaman', 'Portfolio proyek & kontrak kerja perusahaan', 2
FROM sub_categories sc JOIN main_categories mc ON sc.main_category_id = mc.id
WHERE mc.name = 'Profil Perusahaan' AND sc.name = 'Profil Perusahaan'
UNION ALL
SELECT uuid_generate_v4(), sc.id, 'Scan Gambar Hasil Karya Perusahaan', 'Foto & scan hasil pekerjaan proyek-proyek perusahaan', 3
FROM sub_categories sc JOIN main_categories mc ON sc.main_category_id = mc.id
WHERE mc.name = 'Profil Perusahaan' AND sc.name = 'Profil Perusahaan';
