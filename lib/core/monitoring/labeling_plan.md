# Implementasi Fitur Data Labeling (Feedback Loop)

Fitur ini bertujuan untuk mengumpulkan "Kunci Jawaban" (Ground Truth) dari Admin agar model AI bisa belajar dari kesalahannya.

## Perubahan yang Diusulkan

### 1. Database (Supabase) [MODIFY]
Menambahkan kolom `label_final` dan `is_verified` pada tabel `documents`.
- `label_final`: Label yang sudah dikonfirmasi benar oleh Admin.
- `is_verified`: Boolean untuk menandai data ini sudah siap jadi bahan training.

### 2. UI: Document Review Page [MODIFY]
Menambahkan tombol konfirmasi pada hasil prediksi AI.
- Tombol **"Benar"**: Jika prediksi AI sudah tepat.
- Tombol **"Koreksi"**: Jika prediksi AI salah, Admin memilih label yang benar dari dropdown.

### 3. Monitoring Integration [MODIFY]
Mengupdate `MetricsService` untuk mencatat rasio "Prediksi vs Kenyataan" agar kita tahu kapan model harus di-retrain secara otomatis.

## Rencana Verifikasi
1. Melakukan simulasi prediksi AI.
2. Mengklik tombol "Koreksi" dan memilih label baru.
3. Memastikan data tersimpan di Supabase dengan label yang benar.
