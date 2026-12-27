# Yol Haritası

Geliştiriciler: Enes Öztürk, Emre Alma. Teslim: 27 Aralık 2026 23:59 (sunum son hafta).

## Faz 1 – Veritabanı çekirdeği (TAMAM)
- [x] PostgreSQL 18 (Docker, yerel kurulum veya kurulumsuz PGlite)
- [x] Karavana iş modeli: kişi başı giriş ücreti + sipariş, nakit/kart ödeme, personel kaydı
- [x] 14 tablo, kısıtlar, 7 tetikleyici, kısmi indexler
- [x] 13 fonksiyon, 17 prosedür, 17 view
- [x] Roller (giriş/garson/kasiyer/yönetici), yetkiler, maskeleme
- [x] 71 otomatik test (kısıt, kuyruk, hesap/ödeme, yetki, VIP) — `npm run db:test` (ayrı `karavana_test` veritabanında)
- [x] VIP Kulüp: yalnızca VIP üyelerin kata ve 10 ağır oyuna erişimi, veritabanı tetikleyicisiyle (`07_vip_kulup.sql`, `08_vip_musteri.sql`)
- [x] VIP haftalık üyelik ücreti: ödemesi geçerli üye kata ve oyunlara girer, giriş ücreti ödemez (`09_vip_haftalik.sql`)

## Faz 2 – Uygulama ve ön yüz (TAMAM)
- [x] Node.js + Express API, personel girişi (JWT), rol bazlı DB bağlantısı, 12 API testi
- [x] React + Vite ön yüz: masa panosu, oyun kataloğu, bekleme sırası ve seçim, sipariş, kasa, raporlar, yönetim
- [x] Seçim süresi zamanlayıcısı (API içinde)
- [x] Örnek veri: masalar, 50 standart ve 10 VIP oyun, menü, personel (`06_seed.sql`, `07_vip_kulup.sql`)
- [x] Demo akışı ve SQL blokları elle denendi (27 Aralık 2026)

Kapsam dışı: kafenin gerçek verisinin girilmesi. Proje örnek veriyle teslim edilir.

## Faz 3 – Kanıt ve teslim
- [x] `EXPLAIN ANALYZE` index kanıtları betiği → `docs/PERFORMANS.md`
- [x] Yetki/maskeleme kanıtı betiği → `docs/YETKI.md`
- [x] ER diyagramı (`docs/ER.md`), normalizasyon ve anahtar stratejisi (`docs/NORMALIZASYON.md`)
- [x] Sunum içeriği ve demo akışı (`docs/SUNUM.md`)
- [x] Gerçek PostgreSQL 18'de `npm run db:performans` ve `npm run db:yetki` ile raporlar yenilendi (yetki kanıtına VIP denemeleri eklendi)
- [x] Ekran görüntüleri alındı (`docs/ekran/`)
- [x] Sunum şablonu dolduruldu: `docs/Karavana_Sunum.pptx` (17 slayt, konuşma notlarıyla)
- [x] Repo herkese açık, linki sunumda (Kaynakça)
- [x] SQL isterleri dokümanı ve gösterim senaryosu (`docs/SQL_ISTERLER.md`, `docs/DEMO_SENARYO.md`, `db/demo/gosterim.sql`)
- [x] Öğrenci indirimi: öğrenci başına giriş ücretinin `ayar.ogrenci_indirim_orani` kadarı (varsayılan %50), oturuma kopyalanır

## Puan kriteri eşlemesi (RDBMS)
| Kriter | İstenen | Karşılığı | Nerede |
|---|---|---|---|
| Varlık sayısı | ≥ 6 | 14 tablo | `01_schema.sql`, `09_vip_haftalik.sql`, `docs/ER.md` |
| Normalizasyon, anahtar stratejisi | – | 3NF, identity PK, doğal anahtarlara UNIQUE, bilinçli anlık görüntü sütunları | `docs/NORMALIZASYON.md` |
| Constraint | ≥ 5, ≥ 3 tür | PK, FK, UNIQUE, CHECK (40), NOT NULL, kısmi UNIQUE index, tetikleyici kuralları (7 tetikleyici) | `01_schema.sql`, `02_functions.sql`, `07`, `09` |
| Sorgu performansı | – | 13 index (7'si kısmi); 6 sorguda index'li/index'siz ölçüm | `docs/PERFORMANS.md` |
| Stored procedure | ≥ 2 | 17 | `04_procedures.sql`, `07_vip_kulup.sql`, `09_vip_haftalik.sql` |
| View | ≥ 5 | 17 | `03_views.sql`, `07_vip_kulup.sql`, `09_vip_haftalik.sql` |
| Kullanıcı tanımlı fonksiyon | ≥ 2 | 13 | `02_functions.sql`, `07_vip_kulup.sql`, `09_vip_haftalik.sql` |
| Yetkilendirme ve maskeleme | – | 4 grup rol + 4 login rolü, SECURITY DEFINER, maskeli view'lar, bcrypt | `05_security.sql`, `docs/YETKI.md` |
| Ön yüz | – | React uygulaması, rol bazlı ekranlar | `app/web` |
| Test | – | 71 DB + 12 API testi | `db/tests`, `app/api/test` |
