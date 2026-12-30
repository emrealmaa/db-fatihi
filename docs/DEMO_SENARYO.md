# Proje gösterim senaryosu

Toplam ~15 dk: slaytlar 5 dk, uygulama 5 dk, SQL isterleri 5 dk. "A" ve "B" iki sunucu; paylaşımı kendinize göre değiştirin.
SQL kısmının ayrıntısı: [`SQL_ISTERLER.md`](SQL_ISTERLER.md).

## Hazırlık (sunumdan önce)

**Uygulama** (kurulum gerektirmez; veri bellekte, her açılışta temiz başlar):
```bash
npm install
npm run build -w app/web
DB_SURUCU=pglite PGLITE_DIZINI= npm run api        # http://localhost:3001
```

**SQL penceresi** (Docker Desktop açık olmalı):
```bash
cp .env.example .env                               # eski .env varsa önce yedekleyin; POSTGRES_DB=karavana olmalı
make up DB=postgres
npm run db:kur                                     # temiz örnek veri (karavana'daki eski veriyi siler)
docker compose exec postgres psql -U app karavana
```
Uygulama ile SQL penceresi ayrı veritabanlarıdır; biri diğerinin verisini bozmaz.
`db/demo/gosterim.sql` temiz örnek veri ister. Her provadan sonra `npm run db:kur` komutunu tekrar çalıştırın.

> Docker'da bu projenin PostgreSQL 15 ile kurulmuş eski verisi varsa 18 onu açamaz. Önce `make reset` çalıştırın
> (yalnızca bu projenin Docker verisini siler), sonra `make up DB=postgres`.

**Sekmeler:** 1) garson, 2) gizli pencerede kasiyer, 3) başka bir tarayıcıda yönetici. Kullanıcı adları `garson`, `kasiyer`, `yonetici`; parola `karavana123`.
**Editörde açık dosyalar:** `01_schema.sql`, `02_functions.sql`, `04_procedures.sql`, `05_security.sql`, `gosterim.sql`.
**Yedek:** `docs/ekran/` görüntüleri ve provada alınmış bir ekran kaydı.

---

## Bölüm 1 – Giriş (slaytlar, 5 dk)

| Süre | Kim | Konu | Ana cümle |
|---|---|---|---|
| 1 dk | A | Problem ve çözüm | "Popüler oyunun kopyası az, sıra kâğıtta tutuluyor. Biz sırayı, hesabı ve stoğu tek veritabanında topladık." |
| 1 dk | A | Mimari | "Kurallar veritabanında. API personelin rolüyle bağlanır." |
| 1,5 dk | B | ER ve normalizasyon | "14 tablo var, merkezde `oturum`. Hesaplanabilen değeri saklamıyoruz." |
| 1,5 dk | B | Bekleme sırası | "Kopya boşalınca sıradaki masaya ayrılır, başkası alamaz." |

## Bölüm 2 – Uygulama (5 dk)

Başlangıç: masa 1 ve 2 **Root** oynuyor (2 kopyanın ikisi de masada), masa 3 Root sırasında.

| # | Ekran | Yapılacak | Görülecek | Arkada çalışan |
|---|---|---|---|---|
| 1 | Garson · Masalar | Panoyu göster | Masa 1, 2 dolu; masa 3 sırada | `v_masa_durumu` |
| 2 | Garson · Masa 4 | 3 kişi, 1 öğrenci; telefon `05559998877` → Ara → Derya Ak → **Masayı aç** | Müşteri kaydı ve masa aynı anda açılır | `sp_musteri_kaydet`, `sp_oturum_ac` |
| 3 | Garson · Masa 1 | **Oyunu iade et** | Masa 3'te geri sayım başlar | `sp_oyun_bitir`, `sp_sirayi_ilerlet` |
| 4 | Garson · Masa 4 | Oyun listesinde Root'u ara | Root'ta "Başlat" yok, "Sıraya gir" var | `fn_ayrilan_adet` |
| 5 | Garson · Bekleme sırası | Masa 3 → **Oyunu ver** | Root masa 3'te | `sp_oyun_sec` |
| 6 | Garson · Masa 4 | 2 Filtre Kahve, 1 Brownie → **Siparişi gönder** | Brownie "Son 3" iken "Son 2" olur | `sp_siparis_ver` |
| 7 | Garson · Masa 4 | **Spirit Island** → Başlat | ⛔ "Bu oyun sadece VIP üyeler içindir" | `trg_vip_oyun_kontrol` |
| 8 | Yönetici · Raporlar → Müşteriler | Derya'nın satırında **Kart** | 10.000 TL alınır, VIP olur | `sp_vip_uyelik_ode` |
| 9 | Garson · Masa 4 | Spirit Island → Başlat | Bu kez başlar | aynı tetikleyici |
| 10 | Kasiyer · Kasa | Masa 4 → **Kart ile al** → **Onayla ve kapat** | **510 TL** (300 giriş − 50 öğrenci + 260 sipariş); masa boşalır | `sp_oturum_kapat` |
| 11 | Yönetici · Raporlar | Kat geliri, Kritik stok | Kat 2 cirosu 510; Brownie ve Su kritik | `v_kat_gelir`, `v_kritik_stok` |
| 12 | Garson · menüde kilitli **Yönetim** | Tıkla (veya adrese `#/yonetim` yaz) | ⛔ "Bu sayfaya erişim yetkiniz yok" ve uyarı bildirimi | API `enAz()` 403, veritabanı rolü `garson_app` |

- 3. adımdan sonra 5 dakika içinde 5. adıma geçin. Süre dolarsa masa Root sırasının sonuna geçer.
- Zaman kalırsa simülasyon sekmesini 30 saniye gösterin. **En sonda açın**, çünkü yeni veri üretir.

## Bölüm 3 – SQL isterleri (5 dk)

`gosterim.sql` bloklarını sırayla yapıştırın. Her blokta önce editörde kodu, sonra sonucu gösterin.

| Süre | Kim | Blok | Kodda aç | Söyle |
|---|---|---|---|---|
| 20 sn | A | 0 Envanter | – | "14 tablo, 17 view, 17 prosedür, 13 fonksiyon, 7 tetikleyici." |
| 60 sn | A | 3 Kısıtlar | `01_schema.sql:35`, `:124` | "Altı farklı türde kural, altısını da veritabanı reddediyor." |
| 80 sn | B | 4 Prosedür | `04_procedures.sql:159`, `02_functions.sql:139` | "Garson sıra atlatamaz, stoktan fazlasını satamaz." |
| 30 sn | B | 5–6 Fonksiyon, view | `02_functions.sql:57`, `03_views.sql:31` | "Tutar saklanmıyor, o anda hesaplanıyor." |
| 60 sn | A | 7 Yetki | `05_security.sql:23–38` | "Aynı müşteri: garson maskeli, yönetici açık görüyor." |
| 50 sn | B | 9 Performans | `01_schema.sql:196` | "Index'i siliyoruz, Index Scan Seq Scan'e dönüyor." |

Blok 1, 2 ve 8 yedektir; soru gelirse çalıştırın. Bloklar birbirine bağlıdır: 5–7, blok 4'teki masa 4'ü kullanır. 4'ü atlamayın.

## Kapanış (30 sn)
"Kural tek yerde, veritabanında. Uygulama değişse de, biri elle `INSERT` yazsa da aynı kural geçerli."

## Gelebilecek sorular

- **Aynı anda iki garson son kopyayı verirse?** Tetikleyici oyun satırını `FOR UPDATE` ile kilitler (`02_functions.sql:152`). İkinci işlem bekler, sonra "müsait kopya yok" hatası alır.
- **Neden müsait adet sütunu yok?** Türetilmiş değer. Saklansaydı her başlatma ve iadede güncellemek gerekirdi.
- **Sipariş fiyatı neden tekrar ediyor, 3NF bozulmuyor mu?** Hayır. O, sipariş anındaki fiyat; ürünün bugünkü fiyatından ayrı bir bilgi.
- **Garson tabloya erişemiyorsa nasıl sipariş giriyor?** Prosedür `SECURITY DEFINER`, yani sahibinin yetkisiyle çalışıyor.
- **İşlemi kimin yaptığı nasıl biliniyor?** API transaction başında `app.personel_id` ayarlıyor, `fn_aktif_personel()` okuyup personelin aktif olduğunu doğruluyor.
- **Hesap kapanırken hata olursa?** Prosedür tek transaction; ödeme yazılamazsa masa da kapanmaz.

## Sorun çıkarsa
- **Docker açılmadı:** SQL kısmını `SQL_ISTERLER.md` üzerinden anlatın; beklenen cevaplar tabloda yazılı.
- **Bloklar beklenen sonucu vermiyor:** Veri temiz değildir. `npm run db:kur`, sonra blok 0'dan başlayın.
- **Uygulama takıldı:** API'yi yeniden başlatın; veri başa döner.
