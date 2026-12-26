# SQL isterleri: kodda nerede, nasıl gösterilir

Her ister için üç şey var: **kodun yeri** (dosya ve satır), **ne söyleneceği** ve **canlı kanıt**.
Canlı kanıtlar [`db/demo/gosterim.sql`](../db/demo/gosterim.sql) dosyasındaki numaralı bloklardır.
Sunum akışı için: [`DEMO_SENARYO.md`](DEMO_SENARYO.md).

## Özet

| İster | İstenen | Projede | Kod | Canlı blok |
|---|---|---|---|---|
| Varlık sayısı | ≥ 6 | **14 tablo**, 16 yabancı anahtar | `01_schema.sql`, `09_vip_haftalik.sql:20` | 0, 1 |
| Normalizasyon, anahtar stratejisi | – | 3NF, identity PK, doğal anahtarlara UNIQUE | `docs/NORMALIZASYON.md` | 2 |
| Constraint | ≥ 5, ≥ 3 tür | **40 CHECK, 16 FK, 14 PK, 11 UNIQUE**, NOT NULL, 3 kısmi UNIQUE index, 7 tetikleyici | `01_schema.sql`, `02_functions.sql` | 3 |
| Stored procedure | ≥ 2 | **17** | `04_procedures.sql` | 4 |
| Kullanıcı tanımlı fonksiyon | ≥ 2 | **13** (tetikleyici fonksiyonları hariç) | `02_functions.sql` | 5 |
| View | ≥ 5 | **17** | `03_views.sql` | 6 |
| Yetkilendirme ve maskeleme | – | 4 grup rolü, 4 login rolü, maskeli view, bcrypt | `05_security.sql` | 7 |
| Sorgu performansı | – | **13 index** (7'si kısmi) | `01_schema.sql`, `docs/PERFORMANS.md` | 9 |

Sayılar temiz kurulumda PostgreSQL kataloğundan alındı; blok 0 aynı sayımı canlı yapar.
SQL dosyaları `db/postgres/init/` altındadır.

---

## 1. Varlıklar ve ilişkiler
**Kod:** [`01_schema.sql`](../db/postgres/init/01_schema.sql) · diyagram: [`ER.md`](ER.md)

| Tablo | Satır | Görevi |
|---|---|---|
| `ayar` | [10](../db/postgres/init/01_schema.sql#L10) | Tek satırlık işletme ayarları |
| `kullanici` | [24](../db/postgres/init/01_schema.sql#L24) | Müşteri |
| `personel` | [43](../db/postgres/init/01_schema.sql#L43) | Garson, kasiyer, yönetici |
| `kategori`, `oyun` | [63](../db/postgres/init/01_schema.sql#L63), [71](../db/postgres/init/01_schema.sql#L71) | Oyun kataloğu |
| `masa` | [91](../db/postgres/init/01_schema.sql#L91) | Masa, kapasite, kat |
| `oturum` | [104](../db/postgres/init/01_schema.sql#L104) | Masanın açılıp kapanana kadarki hesabı |
| `oturum_oyun` | [130](../db/postgres/init/01_schema.sql#L130) | N:M köprü: oturum – oyun |
| `bekleme` | [147](../db/postgres/init/01_schema.sql#L147) | Oyun bekleme sırası |
| `urun_kategori`, `urun` | [164](../db/postgres/init/01_schema.sql#L164), [171](../db/postgres/init/01_schema.sql#L171) | Menü ve stok |
| `siparis` | [185](../db/postgres/init/01_schema.sql#L185) | N:M köprü: oturum – ürün |
| `odeme` | [201](../db/postgres/init/01_schema.sql#L201) | Hesap ödemesi, oturumla 1:1 |
| `vip_odeme` | [09: 20](../db/postgres/init/09_vip_haftalik.sql#L20) | Haftalık VIP üyelik ödemesi |

**Söylenecek:** Merkezde `oturum` var. Masa, müşteri, personel, oyun, sipariş ve ödeme ona bağlanıyor.

## 2. Normalizasyon ve anahtar stratejisi
**Kod:** `siparis.birim_fiyat` → [`01_schema.sql:185`](../db/postgres/init/01_schema.sql#L185) · ayrıntı: [`NORMALIZASYON.md`](NORMALIZASYON.md)

- Birincil anahtarlar yapay (`GENERATED ALWAYS AS IDENTITY`). Telefon ve masa no gibi doğal anahtarlar `UNIQUE` ile korunuyor.
- Müsait kopya sayısı ve hesap toplamı saklanmıyor, fonksiyonla hesaplanıyor.
- `birim_fiyat`, `giris_ucreti` ve `odeme.tutar` bilerek kopyalanıyor: zam gelse de eski hesap değişmemeli.

**Canlı (blok 2):** Türk Kahvesi 999 TL yapılır; menüde 999,00 görünür, eski sipariş 60,00 kalır. İşlem geri alınır.

## 3. Kısıtlar

| Tür | Kod | Canlı deneme | Veritabanının cevabı |
|---|---|---|---|
| CHECK | [`01:35`](../db/postgres/init/01_schema.sql#L35) `telefon ~ '^05[0-9]{9}$'` | telefon = `12345` | `violates check constraint "ck_kullanici_telefon"` |
| UNIQUE | [`01:34`](../db/postgres/init/01_schema.sql#L34) | başkasının telefonu | `violates unique constraint "uq_kullanici_telefon"` |
| NOT NULL | [`01:26`](../db/postgres/init/01_schema.sql#L26) | ad = NULL | `violates not-null constraint` |
| FOREIGN KEY | [`01:106`](../db/postgres/init/01_schema.sql#L106) `ON DELETE RESTRICT` | geçmişi olan masayı silme | `violates RESTRICT setting of foreign key constraint "oturum_masa_id_fkey"` |
| Kısmi UNIQUE index | [`01:124`](../db/postgres/init/01_schema.sql#L124) | dolu masaya ikinci oturum | `violates unique constraint "uq_oturum_masa_acik"` |
| Tetikleyici | [`02:121`](../db/postgres/init/02_functions.sql#L121) | 4 kişilik masaya 10 kişi | `Kişi sayısı (10) masa kapasitesini (4) aşıyor` |

En iyi örnek, "bir masada tek açık oturum" kuralının tek satırla yazılması:
```sql
CREATE UNIQUE INDEX uq_oturum_masa_acik ON oturum (masa_id) WHERE kapanis IS NULL;
```

**7 tetikleyici**

| Tetikleyici | Tablo | Kural | Kod |
|---|---|---|---|
| `trg_oturum_kontrol` | oturum | Masa kapasitesi aşılamaz | [`02:132`](../db/postgres/init/02_functions.sql#L132) |
| `trg_oturum_oyun_kontrol` | oturum_oyun | Müsait kopya, oyuncu sayısı, sıra atlama yasağı | [`02:180`](../db/postgres/init/02_functions.sql#L180) |
| `trg_siparis_kapali_oturum` | siparis | Kapanmış hesaba sipariş eklenemez | [`02:193`](../db/postgres/init/02_functions.sql#L193) |
| `trg_vip_oyun_kontrol` | oturum_oyun | VIP oyun yalnızca VIP üyeye | [`07:45`](../db/postgres/init/07_vip_kulup.sql#L45) |
| `trg_vip_bekleme_kontrol` | bekleme | Aynı kural bekleme sırasında | [`07:47`](../db/postgres/init/07_vip_kulup.sql#L47) |
| `trg_vip_kat_kontrol` | oturum | VIP kata yalnızca ödemesi geçerli üye | [`09:54`](../db/postgres/init/09_vip_haftalik.sql#L54) |
| `trg_vip_ucretsiz` | oturum | Geçerli VIP üyeden giriş ücreti alınmaz | [`09:81`](../db/postgres/init/09_vip_haftalik.sql#L81) |

## 4. Stored procedure
**Kod:** [`04_procedures.sql`](../db/postgres/init/04_procedures.sql). Koddan şu üçünü açmak yeterli:

1. **`sp_oturum_kapat`** ([satır 199](../db/postgres/init/04_procedures.sql#L199)): oyunu iade eder, sıradan çıkarır, toplamı hesaplar, masayı kapatır, ödemeyi yazar, sırayı ilerletir. Bir adım hata verirse hepsi geri alınır.
2. **`sp_siparis_ver`** ([satır 159](../db/postgres/init/04_procedures.sql#L159)): ürünü `FOR UPDATE` ile kilitler, stoğu kontrol edip düşer, siparişi o anki fiyatla yazar.
3. **`sp_sirayi_ilerlet`** ([satır 42](../db/postgres/init/04_procedures.sql#L42)): boşalan kopyayı o oyunu bekleyen ilk masaya ayırır.

**Canlı (blok 4):**

| Çağrı | Sonuç |
|---|---|
| `CALL sp_oturum_ac(4, 3, 4, NULL)` | oturum 4 açılır |
| `CALL sp_siparis_ver(4, 10, 5, NULL)` | ⛔ `Brownie için yeterli stok yok (stok: 2, istenen: 5)` |
| `CALL sp_oyun_bitir(1)` | masa 3: `BEKLIYOR` → `SECIM_HAKKI` |
| `CALL sp_oyun_baslat(4, 1, NULL)` | ⛔ `Root kopyası sıradaki masa 3 için ayrıldı...` |
| `CALL sp_oyun_sec(1, NULL)` | masa 3 Root'u alır |

<details><summary>17 prosedürün tamamı</summary>

`sp_musteri_kaydet`, `sp_oturum_ac`, `sp_sirayi_ilerlet`, `sp_bekleme_ekle`, `sp_bekleme_iptal`, `sp_oyun_baslat`, `sp_oyun_sec`,
`sp_oyun_bitir`, `sp_secim_suresi_doldur`, `sp_siparis_ver`, `sp_siparis_iptal`, `sp_oturum_kapat`, `sp_personel_ekle`,
`sp_personel_parola`, `sp_stok_ekle` (04) · `sp_musteri_vip` (07) · `sp_vip_uyelik_ode` (09)
</details>

## 5. Kullanıcı tanımlı fonksiyon
**Kod:** [`02_functions.sql`](../db/postgres/init/02_functions.sql)

- **`fn_musait_adet`** ([satır 41](../db/postgres/init/02_functions.sql#L41)): toplam kopya eksi masadaki kopya.
- **`fn_hesap_detay`** ([satır 57](../db/postgres/init/02_functions.sql#L57)): tablo döndürür; giriş × kişi + sipariş − indirim.
- **`fn_telefon_maskele`** ([satır 4](../db/postgres/init/02_functions.sql#L4)): `05321234567` → `0532*****67`.

**Canlı (blok 5):** `SELECT * FROM fn_hesap_detay(4)` → giriş 300 + sipariş 240 = **540 TL**.

<details><summary>13 fonksiyonun tamamı</summary>

`fn_telefon_maskele`, `fn_email_maskele`, `fn_ad_maskele`, `fn_aktif_personel`, `fn_musait_adet`, `fn_ayrilan_adet`, `fn_hesap_detay`,
`fn_hesap_hesapla`, `fn_donem_ozeti`, `fn_musteri_bul`, `fn_personel_giris` (02) · `fn_oturum_vip_mi` (07, 09'da yenilendi) · `fn_vip_aktif` (09)
</details>

## 6. View
**Kod:** [`03_views.sql`](../db/postgres/init/03_views.sql)

- **`v_bekleme_sirasi`** ([satır 31](../db/postgres/init/03_views.sql#L31)): `row_number() OVER (PARTITION BY oyun_id ...)` ile her oyunun kendi sırası.
- **`v_acik_hesaplar`** ([satır 65](../db/postgres/init/03_views.sql#L65)): `CROSS JOIN LATERAL fn_hesap_detay(...)` ile anlık tutar.
- **`v_musteri_maskeli`** ([07: 110](../db/postgres/init/07_vip_kulup.sql#L110)): garson ve kasiyerin gördüğü müşteri listesi.
- **`v_kat_gelir`** ([07: 139](../db/postgres/init/07_vip_kulup.sql#L139)): kat bazında gelir, `FILTER` ile yemek/içecek kırılımı.

<details><summary>17 view'ın tamamı</summary>

`v_musait_oyunlar`, `v_masa_durumu`, `v_bekleme_sirasi`, `v_musteri_maskeli`, `v_menu`, `v_oturum_siparisleri`, `v_acik_hesaplar`,
`v_gunluk_ciro`, `v_oyun_populerlik`, `v_personel_maskeli`, `v_personel_performans`, `v_kritik_stok`, `v_urun_satis` (03) ·
`v_vip_oyun_kullanimi`, `v_kat_gelir` (07) · `v_musteri_segment`, `v_vip_uyelik_gelir` (09)
</details>

## 7. Yetkilendirme ve maskeleme
**Kod:** [`05_security.sql`](../db/postgres/init/05_security.sql) (GRANT'ler: [satır 15–45](../db/postgres/init/05_security.sql#L15)) · parola: `crypt(..., gen_salt('bf'))` → [`04:223`](../db/postgres/init/04_procedures.sql#L223)

| Deneme (blok 7) | Rol | Sonuç |
|---|---|---|
| `SELECT * FROM kullanici` | garson | ⛔ `permission denied for table kullanici` |
| `SELECT ... FROM v_musteri_maskeli` | garson | `A***`, `Y*****`, `0532*****67` |
| `INSERT INTO siparis ...` | garson | ⛔ `permission denied for table siparis` |
| `CALL sp_oturum_kapat(4, 'KART', NULL)` | garson | ⛔ `permission denied for procedure sp_oturum_kapat` |
| aynı çağrı | kasiyer | 540,00 |
| `SELECT ... FROM kullanici` | yönetici | Ayşe Yılmaz, `05321234567` |

**Söylenecek:** Garson tabloya yazamıyor ama `sp_siparis_ver` ile sipariş girebiliyor. Bunu prosedürdeki `SECURITY DEFINER` sağlıyor.

## 8. VIP kuralı: tetikleyici, prosedür ve yetki birlikte
**Kod:** [`07:34`](../db/postgres/init/07_vip_kulup.sql#L34), [`09:39`](../db/postgres/init/09_vip_haftalik.sql#L39), [`09:90`](../db/postgres/init/09_vip_haftalik.sql#L90)

**Canlı (blok 8):** Standart müşteriye Spirit Island → ⛔ `VIP_OYUN_YETKISIZ`. Kasiyer `sp_vip_uyelik_ode` ile 10.000 TL üyelik ücretini alır, aynı çağrı bu kez çalışır.
`sp_musteri_vip` tek başına yetmez; geçerli bir haftalık ödeme de gerekir.

## 9. Sorgu performansı
**Kod:** index'ler [`01:124–126`](../db/postgres/init/01_schema.sql#L124), [`139–141`](../db/postgres/init/01_schema.sql#L139), [`158–161`](../db/postgres/init/01_schema.sql#L158), [`196–197`](../db/postgres/init/01_schema.sql#L196), [`212`](../db/postgres/init/01_schema.sql#L212) · ölçüm: [`PERFORMANS.md`](PERFORMANS.md)

100.000 oturum ve 400.000 siparişle ölçülen örnekler (PostgreSQL, 5 çalıştırmanın medyanı):

| Sorgu | Index'li | Index'siz | Hızlanma |
|---|---:|---:|---:|
| Bir hesabın siparişleri | 0,040 ms | 64,633 ms | 1.616× |
| Bir oyunun masadaki kopyaları | 0,026 ms | 15,445 ms | 594× |
| Masanın açık oturumu | 0,085 ms | 23,353 ms | 275× |

**Canlı (blok 9):** 200.000 sipariş eklenir, `EXPLAIN ANALYZE` **Index Scan** gösterir. `DROP INDEX` sonrası aynı sorgu **Seq Scan** olur. Sonunda `ROLLBACK` ile her şey geri alınır.
Küçük tabloda PostgreSQL index'i kullanmayabilir; veri bu yüzden ekleniyor.
