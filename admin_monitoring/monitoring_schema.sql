-- =====================================================
-- ADMIN MONITORING — Supabase Schema
-- =====================================================
-- Jalankan SQL ini di Supabase Dashboard → SQL Editor
-- untuk aplikasi Admin Monitoring.
-- =====================================================

-- 1. TABEL PROYEK (Projects)
CREATE TABLE IF NOT EXISTS monitoring_projects (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'Aktif', -- Aktif, Selesai, Terlambat
  progress DECIMAL(5,2) DEFAULT 0.00,
  location TEXT,
  image_url TEXT,
  start_date TIMESTAMPTZ,
  end_date TIMESTAMPTZ,
  created_at TIMESTAMPTZ DEFAULT now()
);

-- 2. TABEL REGU/TIM (Teams)
CREATE TABLE IF NOT EXISTS monitoring_teams (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  description TEXT,
  category TEXT NOT NULL DEFAULT 'Di Lokasi', -- Di Lokasi, Jarak Jauh
  attendance_rate DECIMAL(5,2) DEFAULT 0.00,
  icon TEXT DEFAULT 'people',
  created_at TIMESTAMPTZ DEFAULT now()
);

-- 3. TABEL ANGGARAN (Budgets)
CREATE TABLE IF NOT EXISTS monitoring_budgets (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  project_id UUID REFERENCES monitoring_projects(id) ON DELETE CASCADE,
  category TEXT NOT NULL, -- Sistem Desain, Pengembangan, Pemasaran, dll
  total_budget DECIMAL(15,2) NOT NULL DEFAULT 0.00,
  spent_amount DECIMAL(15,2) NOT NULL DEFAULT 0.00,
  created_at TIMESTAMPTZ DEFAULT now()
);

-- 4. TABEL AKTIVITAS (Activities)
CREATE TABLE IF NOT EXISTS monitoring_activities (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  project_id UUID REFERENCES monitoring_projects(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  subtitle TEXT,
  icon TEXT DEFAULT 'notification_important',
  created_at TIMESTAMPTZ DEFAULT now()
);

-- 5. TABEL PERSETUJUAN (Approvals)
CREATE TABLE IF NOT EXISTS monitoring_approvals (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  type TEXT NOT NULL, -- report, budget, timeline, access
  title TEXT NOT NULL,
  subtitle TEXT,
  description TEXT,
  priority TEXT DEFAULT 'Sedang', -- Rendah, Sedang, Tinggi, Mendesak
  status TEXT DEFAULT 'Menunggu', -- Menunggu, Disetujui, Ditolak
  amount DECIMAL(15,2),
  old_amount DECIMAL(15,2),
  new_date TIMESTAMPTZ,
  old_date TIMESTAMPTZ,
  requester_id UUID REFERENCES auth.users(id),
  created_at TIMESTAMPTZ DEFAULT now()
);

-- Row Level Security (RLS)
ALTER TABLE monitoring_projects ENABLE ROW LEVEL SECURITY;
ALTER TABLE monitoring_teams ENABLE ROW LEVEL SECURITY;
ALTER TABLE monitoring_budgets ENABLE ROW LEVEL SECURITY;
ALTER TABLE monitoring_activities ENABLE ROW LEVEL SECURITY;
ALTER TABLE monitoring_approvals ENABLE ROW LEVEL SECURITY;

-- Policies for authenticated users
CREATE POLICY "Authenticated users can managed monitoring_projects" ON monitoring_projects FOR ALL TO authenticated USING (true) WITH CHECK (true);
CREATE POLICY "Authenticated users can managed monitoring_teams" ON monitoring_teams FOR ALL TO authenticated USING (true) WITH CHECK (true);
CREATE POLICY "Authenticated users can managed monitoring_budgets" ON monitoring_budgets FOR ALL TO authenticated USING (true) WITH CHECK (true);
CREATE POLICY "Authenticated users can managed monitoring_activities" ON monitoring_activities FOR ALL TO authenticated USING (true) WITH CHECK (true);
CREATE POLICY "Authenticated users can managed monitoring_approvals" ON monitoring_approvals FOR ALL TO authenticated USING (true) WITH CHECK (true);

-- ============ SEED DATA ============

-- Seed Projects
INSERT INTO monitoring_projects (name, status, progress, location, image_url) VALUES
('Situs A - Pekerjaan Fondasi', 'Aktif', 85.00, 'Jakarta Selatan', 'https://images.unsplash.com/photo-1541888946425-d81bb19480c5?q=80&w=2070&auto=format&fit=crop'),
('Pembangunan Ruko Wijaya', 'Selesai', 100.00, 'Bandung', null),
('Renovasi Kantor Pusat', 'Terlambat', 45.00, 'Surabaya', null);

-- Seed Teams
INSERT INTO monitoring_teams (name, description, category, attendance_rate, icon) VALUES
('Regu Alpha', 'Pekerjaan Fondasi & Beton', 'Di Lokasi', 95.00, 'engineering'),
('Regu Beta', 'Instalasi Listrik • Lantai 3', 'Di Lokasi', 98.00, 'electrical_services'),
('Unit Desain', 'Jarak Jauh • Riset UI', 'Jarak Jauh', 80.00, 'design_services');

-- Seed Budgets
INSERT INTO monitoring_budgets (project_id, category, total_budget, spent_amount)
SELECT id, 'Sistem Desain', 30000, 24000 FROM monitoring_projects WHERE name = 'Situs A - Pekerjaan Fondasi';
INSERT INTO monitoring_budgets (project_id, category, total_budget, spent_amount)
SELECT id, 'Pengembangan', 50000, 45000 FROM monitoring_projects WHERE name = 'Situs A - Pekerjaan Fondasi';

-- Seed Activities
INSERT INTO monitoring_activities (project_id, title, subtitle, icon)
SELECT id, 'Proposal baru dibuat', 'Proyek Alpha • 2mnt yang lalu', 'description' FROM monitoring_projects WHERE name = 'Situs A - Pekerjaan Fondasi';

-- Seed Approvals
INSERT INTO monitoring_approvals (type, title, subtitle, description, priority, status) VALUES
('report', 'Laporan Kunjungan Lapangan', 'Diajukan oleh John Doe • 2 jam lalu', 'Pemeriksaan pengecoran pondasi diperlukan.', 'Mendesak', 'Menunggu'),
('budget', 'Pengajuan Anggaran Tambahan', 'Diajukan oleh Sarah Smith • 4 jam lalu', 'Pembelian material beton tambahan.', 'Sedang', 'Menunggu');
