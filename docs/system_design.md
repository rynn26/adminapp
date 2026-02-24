# Desain Sistem — PT Tejacipta Rekasarana DMS

## Arsitektur Sistem

```mermaid
graph TB
    subgraph "Frontend - Flutter Web App"
        UI["Pages (UI Layer)"]
        SVC["Service Layer"]
    end

    subgraph "Backend - Supabase"
        AUTH["Supabase Auth"]
        DB["PostgreSQL Database"]
        STORAGE["Supabase Storage"]
        RLS["Row Level Security"]
    end

    UI --> SVC
    SVC --> AUTH
    SVC --> DB
    SVC --> STORAGE
    RLS --> DB
```

## Flowchart — Alur Autentikasi

```mermaid
flowchart TD
    A([Buka Aplikasi]) --> B[Tampilkan Login Page]
    B --> C[Isi Email & Password]
    C --> D{Supabase Auth\nsignInWithPassword}
    D -->|Berhasil| E[Redirect ke Dashboard]
    D -->|Gagal| F[Tampilkan Error Message]
    F --> C
    E --> G[Fetch Data dari Database]
    G --> H[Tampilkan Dashboard]

    H --> I{Logout?}
    I -->|Ya| J[Supabase signOut]
    J --> B
    I -->|Tidak| K[Lanjut Menggunakan App]
```

## Flowchart — CRUD Dokumen

```mermaid
flowchart TD
    START([Dashboard]) --> CAT[Pilih Kategori Utama]
    CAT --> SUB[Pilih Sub-Kategori]
    SUB --> LIST[Daftar Dokumen]

    LIST --> CREATE[➕ Tambah Dokumen]
    LIST --> READ[👁 Review Dokumen]
    LIST --> EDIT[✏️ Edit Dokumen]
    LIST --> DELETE[🗑 Hapus Dokumen]

    CREATE --> F1[Isi Nama + Tipe]
    F1 --> F2[INSERT ke Supabase]
    F2 --> LIST

    READ --> R1{Tipe File?}
    R1 -->|PDF| R2[Preview iframe]
    R1 -->|Image| R3[Preview InteractiveViewer]
    R1 -->|Word| R4[Tombol Download]
    R1 -->|Excel| R5[Tidak ada preview]

    EDIT --> E1[Dialog Edit: Nama/Tipe/Status]
    E1 --> E2[UPDATE di Supabase]
    E2 --> LIST

    DELETE --> D1[Konfirmasi Hapus]
    D1 -->|Ya| D2[DELETE dari Supabase]
    D2 --> LIST
    D1 -->|Tidak| LIST
```

## Flowchart — Upload Dokumen

```mermaid
flowchart TD
    A([Halaman Upload]) --> B[Pilih Kategori Utama]
    B --> C[Fetch Sub-Kategori dari DB]
    C --> D[Pilih Sub-Kategori]
    D --> E[Isi Nama Dokumen]
    E --> F[Pilih Tipe File]
    F --> G{Ada File Lampiran?}
    G -->|Ya| H[Upload ke Supabase Storage]
    H --> I[Dapatkan Public URL]
    I --> J[INSERT Record + file_url]
    G -->|Tidak| K[INSERT Record tanpa file_url]
    J --> L[Sukses ✅]
    K --> L
```

## Flowchart — Export Dokumen

```mermaid
flowchart TD
    A([Pilih Dokumen/Kategori]) --> B{Format Export?}
    B -->|PDF| C[Generate PDF dengan Company Header]
    B -->|Excel| D[Generate Spreadsheet dengan Data Tabel]
    C --> E[Download File PDF]
    D --> F[Download File Excel]
```

## Database Schema (ERD)

```mermaid
erDiagram
    auth_users ||--o{ documents : "uploaded_by"
    main_categories ||--o{ sub_categories : "has"
    sub_categories ||--o{ documents : "contains"

    auth_users {
        uuid id PK
        text email
        text encrypted_password
    }

    main_categories {
        uuid id PK
        text name
        text description
        text icon_name
        text color
        int sort_order
    }

    sub_categories {
        uuid id PK
        uuid main_category_id FK
        text name
        text icon
        int sort_order
    }

    documents {
        uuid id PK
        uuid sub_category_id FK
        text name
        text type
        text status
        text file_url
        text description
        timestamp uploaded_at
        uuid uploaded_by FK
    }
```

## Struktur File Aplikasi

```
lib/
├── main.dart                     # Entry point + Supabase init
├── Login.dart                    # Login page (Supabase Auth)
├── AdminHome.dart                # Bottom nav controller
├── DashboardPage.dart            # Statistics + quick actions
├── DocPage.dart                  # Category grid view
├── UploadPage.dart               # Upload form
├── ProfilePage.dart              # User profile + logout
├── config/
│   └── supabase_config.dart      # URL + Anon Key
├── models/
│   └── document_category.dart    # Data models (MainCategory, SubCategory, DocumentItem)
├── services/
│   ├── supabase_service.dart     # CRUD + Auth + Storage
│   └── export_service.dart       # PDF/Excel export
├── pages/
│   ├── sub_category_page.dart    # Sub-category list
│   ├── document_list_page.dart   # Document list + CRUD UI
│   └── document_review_page.dart # Preview PDF/Image/Word
└── data/
    └── document_data.dart        # (Legacy) static data
```

## Teknologi yang Digunakan

| Layer | Teknologi |
|---|---|
| Frontend | Flutter Web (Dart) |
| Backend | Supabase (PostgreSQL + Auth + Storage) |
| Auth | Supabase Auth (email/password) |
| Database | PostgreSQL via Supabase |
| File Storage | Supabase Storage (bucket: documents) |
| PDF Export | `pdf` + `printing` packages |
| Excel Export | `excel` package |
| Security | Row Level Security (RLS) |
