-- =====================================================================
-- 06_indeks.sql
-- Pemilik : Kenzie
-- Fase    : F2 objek-sql
-- Butuh   : 01_struktur.sql dan 02_data.sql
-- Sumber  : PRD bagian 8 dan 9, panduan Kafka
-- Tautan  : ../../docs/PRD.md dan ../../docs/panduan-anggota-5-keamanan-indeks.md
-- =====================================================================
-- MySQL 8.0 tidak mendukung DROP INDEX IF EXISTS. Periksa metadata
-- sebelum menghapus indeks agar skrip dapat dijalankan ulang.
--
-- Daftar TODO Kenzie. Ganti [ ] menjadi [x] setelah indeks dibuktikan.
-- [x] idx_pasien_nama pada pasien(nama_pasien)
-- [x] idx_kunjungan_tanggal pada kunjungan(tanggal_kunjungan, id_jadwal)
-- [x] EXPLAIN sebelum dan sesudah untuk kedua query
-- [x] SHOW INDEX dan bukti ke verify.sh bagian D

USE klinik_pratama;

-- ---------------------------------------------------------------------
-- 1. idx_pasien_nama
--    Melayani pencarian awalan nama: nama_pasien LIKE 'A%'.
--    Sebelum: type ALL, key NULL, rows 10. Sesudah: type range,
--    key idx_pasien_nama, rows 1.
-- ---------------------------------------------------------------------
SET @sql_hapus_indeks = IF(
    EXISTS (
        SELECT 1 FROM information_schema.statistics
        WHERE table_schema = DATABASE() AND table_name = 'pasien'
          AND index_name = 'idx_pasien_nama'
    ),
    'DROP INDEX idx_pasien_nama ON pasien',
    'DO 0'
);
PREPARE hapus_indeks FROM @sql_hapus_indeks;
EXECUTE hapus_indeks;
DEALLOCATE PREPARE hapus_indeks;

SELECT '--- EXPLAIN sebelum idx_pasien_nama ---' AS bukti;
EXPLAIN SELECT * FROM pasien WHERE nama_pasien LIKE 'A%';

CREATE INDEX idx_pasien_nama ON pasien (nama_pasien);

SELECT '--- EXPLAIN sesudah idx_pasien_nama ---' AS bukti;
EXPLAIN SELECT * FROM pasien WHERE nama_pasien LIKE 'A%';

-- ---------------------------------------------------------------------
-- 2. idx_kunjungan_tanggal
--    Melayani penyaringan tanggal: tanggal_kunjungan = '2026-09-10'.
--    Kolom tanggal diletakkan lebih dulu karena dipakai sendirian pada
--    penyaringan; kolom kedua melayani laporan tanggal sekaligus jadwal.
--    Sebelum: type ALL, key NULL, rows 14. Sesudah: type ref,
--    key idx_kunjungan_tanggal, rows 1.
-- ---------------------------------------------------------------------
SET @sql_hapus_indeks = IF(
    EXISTS (
        SELECT 1 FROM information_schema.statistics
        WHERE table_schema = DATABASE() AND table_name = 'kunjungan'
          AND index_name = 'idx_kunjungan_tanggal'
    ),
    'DROP INDEX idx_kunjungan_tanggal ON kunjungan',
    'DO 0'
);
PREPARE hapus_indeks FROM @sql_hapus_indeks;
EXECUTE hapus_indeks;
DEALLOCATE PREPARE hapus_indeks;

SELECT '--- EXPLAIN sebelum idx_kunjungan_tanggal ---' AS bukti;
EXPLAIN SELECT * FROM kunjungan WHERE tanggal_kunjungan = '2026-09-10';

CREATE INDEX idx_kunjungan_tanggal ON kunjungan (tanggal_kunjungan, id_jadwal);

SELECT '--- EXPLAIN sesudah idx_kunjungan_tanggal ---' AS bukti;
EXPLAIN SELECT * FROM kunjungan WHERE tanggal_kunjungan = '2026-09-10';

-- ---------------------------------------------------------------------
-- 3. Bukti struktur indeks
-- ---------------------------------------------------------------------
SHOW INDEX FROM pasien;
SHOW INDEX FROM kunjungan;

-- ---------------------------------------------------------------------
-- Pemeriksaan
-- ---------------------------------------------------------------------
--   bash tools/reset-db.sh
--     Harapan: seluruh berkas 01 sampai 06 selesai tanpa galat,
--     database klinik_pratama berisi 2 indeks.
--   bash tools/run-sql.sh 06 dua kali tanpa reset.
--     Harapan: tidak ada galat nama indeks ganda; kedua EXPLAIN awal
--     tetap menunjukkan rencana tanpa indeks target.
--   bash tools/verify.sh
--     Harapan: 34 pemeriksaan lulus, termasuk bagian D dua pemeriksaan
--     yang membaca kolom key dari EXPLAIN untuk kedua indeks.
-- =====================================================================
