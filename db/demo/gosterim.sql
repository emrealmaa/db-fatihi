-- Karavana – isterlerin canlı gösterimi (docs/SQL_ISTERLER.md ile aynı sırada)
-- TEMİZ örnek veride çalıştırın; id'ler (oturum 4, 5 ...) buna göre yazıldı.
--   docker compose exec postgres psql -U app karavana     (veya pgAdmin / DBeaver, yönetici kullanıcıyla)
-- Blokları tek tek yapıştırın. "-- HATA BEKLENİR" satırlarında veritabanının reddetmesi gösterilir.

-- ============ 0) Envanter: nesne sayıları doğrudan katalogdan
SELECT (SELECT count(*) FROM pg_tables WHERE schemaname = 'public')                                   AS tablo,
       (SELECT count(*) FROM pg_views  WHERE schemaname = 'public')                                   AS view_sayisi,
       (SELECT count(*) FROM pg_proc WHERE proname LIKE 'sp\_%' AND prokind = 'p')                    AS prosedur,
       (SELECT count(*) FROM pg_proc WHERE proname LIKE 'fn\_%' AND prokind = 'f')                    AS fonksiyon,
       (SELECT count(*) FROM pg_trigger WHERE NOT tgisinternal)                                       AS tetikleyici;

-- ============ 1) Varlıklar ve ilişkiler (yabancı anahtarlar)
SELECT conrelid::regclass AS tablo, confrelid::regclass AS bagli_oldugu, pg_get_constraintdef(oid) AS tanim
FROM pg_constraint WHERE contype = 'f' AND connamespace = 'public'::regnamespace ORDER BY 1, 2;

-- ============ 2) Normalizasyon: fiyat değişse de eski siparişin tutarı değişmez (anlık görüntü sütunu)
BEGIN;
UPDATE urun SET fiyat = 999 WHERE ad = 'Türk Kahvesi';
SELECT u.ad, u.fiyat AS menudeki_fiyat, s.birim_fiyat AS siparisteki_fiyat
FROM siparis s JOIN urun u ON u.id = s.urun_id WHERE u.ad = 'Türk Kahvesi';
ROLLBACK;

-- ============ 3) Kısıtlar
SELECT CASE contype WHEN 'p' THEN 'PRIMARY KEY' WHEN 'f' THEN 'FOREIGN KEY' WHEN 'u' THEN 'UNIQUE' WHEN 'c' THEN 'CHECK' END AS tur,
       count(*) FROM pg_constraint
WHERE connamespace = 'public'::regnamespace AND contype IN ('p','f','u','c') GROUP BY 1 ORDER BY 1;
-- CHECK · HATA BEKLENİR (ck_kullanici_telefon)
UPDATE kullanici SET telefon = '12345' WHERE id = 1;
-- UNIQUE · HATA BEKLENİR (uq_kullanici_telefon)
UPDATE kullanici SET telefon = '05321234567' WHERE id = 2;
-- NOT NULL · HATA BEKLENİR
UPDATE kullanici SET ad = NULL WHERE id = 1;
-- FOREIGN KEY (RESTRICT) · HATA BEKLENİR: geçmişi olan masa silinemez
DELETE FROM masa WHERE id = 1;
-- Kısmi UNIQUE index · HATA BEKLENİR (uq_oturum_masa_acik): masada tek açık oturum
UPDATE oturum SET masa_id = 1 WHERE id = 2;
-- Tetikleyici · HATA BEKLENİR (trg_oturum_kontrol): 4 kişilik masaya 10 kişi
UPDATE oturum SET kisi_sayisi = 10 WHERE id = 1;

-- ============ 4) Stored procedure: masa aç → oyun → sipariş (garson rolüyle)
SET ROLE garson_app;
SET app.personel_id = '3';                       -- Selin (garson)
CALL sp_oturum_ac(4, 3, 4, NULL);                -- masa 4, 3 kişi, müşteri 4 → oturum 4
CALL sp_siparis_ver(4, 1, 2, NULL);              -- 2 Türk Kahvesi
CALL sp_siparis_ver(4, 10, 1, NULL);             -- 1 Brownie (stok 3 → 2)
-- HATA BEKLENİR: stok yetersiz
CALL sp_siparis_ver(4, 10, 5, NULL);

-- Bekleme sırası: masa 1 ve 2 Root oynuyor, masa 3 Root sırasında
SELECT oyun_sira, masa_no, oyun, durum FROM v_bekleme_sirasi;
CALL sp_oyun_bitir(1);                           -- masa 1 Root'u iade eder → kopya masa 3'e ayrılır
SELECT oyun_sira, masa_no, oyun, durum FROM v_bekleme_sirasi;
-- HATA BEKLENİR (trg_oturum_oyun_kontrol): masa 4 sıra atlayamaz
CALL sp_oyun_baslat(4, 1, NULL);
CALL sp_oyun_baslat(4, 8, NULL);                 -- Azul serbest
CALL sp_oyun_sec(1, NULL);                       -- masa 3 ayrılan Root'u alır
SELECT masa_no, durum, kisi_sayisi, oynanan_oyun FROM v_masa_durumu WHERE durum = 'DOLU' ORDER BY masa_no;

-- ============ 5) Fonksiyonlar
SELECT fn_musait_adet(8) AS azul_musait, fn_telefon_maskele('05321234567') AS maskeli;
SET ROLE kasiyer_app;
SELECT * FROM fn_hesap_detay(4);                 -- giriş × kişi + sipariş - indirim

-- ============ 6) View'lar
SELECT ad, kategori, toplam_adet, musait_adet, alinabilir_adet, bekleyen_masa FROM v_musait_oyunlar WHERE oyun_id IN (1, 8);
SELECT masa_no, musteri, giris_toplam, siparis_toplam, toplam FROM v_acik_hesaplar ORDER BY masa_no;

-- ============ 7) Yetkilendirme ve maskeleme
SET ROLE garson_app;
-- HATA BEKLENİR: ham müşteri tablosu
SELECT * FROM kullanici;
SELECT ad, soyad, telefon, email FROM v_musteri_maskeli WHERE id = 1;
-- HATA BEKLENİR: tabloya doğrudan yazma
INSERT INTO siparis (oturum_id, urun_id, personel_id, adet, birim_fiyat) VALUES (4, 1, 3, 1, 0);
-- HATA BEKLENİR: garson hesap kapatamaz
CALL sp_oturum_kapat(4, 'KART', NULL);
SET ROLE kasiyer_app;
SET app.personel_id = '2';                       -- Ali (kasiyer)
CALL sp_oturum_kapat(4, 'KART', NULL);           -- tek transaction: iade + hesap + ödeme + masa boşalır
SELECT * FROM v_gunluk_ciro;
SET ROLE yonetici_app;
SELECT ad, soyad, telefon, email FROM kullanici WHERE id = 1;                       -- yönetici maskesiz görür
SELECT kullanici_adi, left(parola_hash, 7) || '...' AS bcrypt FROM personel LIMIT 1;

-- ============ 8) VIP kuralı: tetikleyici + üyelik ödemesi
SET ROLE garson_app;
SET app.personel_id = '3';
CALL sp_oturum_ac(8, 3, 5, NULL);                -- masa 8, standart müşteri 5 → oturum 5
SELECT oyun_id, ad, vip_ozel FROM v_musait_oyunlar WHERE ad = 'Spirit Island';      -- oyun_id = 54
-- HATA BEKLENİR (VIP_OYUN_YETKISIZ)
CALL sp_oyun_baslat(5, 54, NULL);
SET ROLE kasiyer_app;
SET app.personel_id = '2';
CALL sp_vip_uyelik_ode(5, 'KART', NULL, NULL, NULL);   -- haftalık üyelik ücreti alınır
CALL sp_oyun_baslat(5, 54, NULL);                      -- aynı çağrı artık çalışır
-- HATA BEKLENİR (VIP_KAT_YETKISIZ): standart müşteri 6, VIP kattaki masa 5
CALL sp_oturum_ac(5, 2, 6, NULL);

-- ============ 9) Sorgu performansı: aynı sorgu index'li ve index'siz (hepsi geri alınır)
RESET ROLE;
BEGIN;
ALTER TABLE oturum  DISABLE TRIGGER USER;
ALTER TABLE siparis DISABLE TRIGGER USER;
INSERT INTO oturum (id, masa_id, kullanici_id, personel_id, kisi_sayisi, giris_ucreti, acilis, kapanis)
OVERRIDING SYSTEM VALUE
SELECT 1000000 + g, 1, 1, 3, 2, 100, now() - interval '2 hours', now() - interval '1 hour' FROM generate_series(1, 50000) g;
INSERT INTO siparis (oturum_id, urun_id, personel_id, adet, birim_fiyat)
SELECT 1000000 + g, 1, 3, 1, 60 FROM generate_series(1, 50000) g, generate_series(1, 4);
ANALYZE siparis;
EXPLAIN ANALYZE SELECT sum(adet * birim_fiyat) FROM siparis WHERE oturum_id = 1004242;   -- Index Scan
DROP INDEX ix_siparis_oturum;
EXPLAIN ANALYZE SELECT sum(adet * birim_fiyat) FROM siparis WHERE oturum_id = 1004242;   -- Seq Scan
ROLLBACK;
