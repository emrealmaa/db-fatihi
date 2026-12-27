# Sunum içeriği ve demo akışı

Hazır sunum: `docs/Karavana_Sunum.pptx` (şablon doldurulmuş, konuşma notlarıyla). Bu dosya içeriğin kaynağıdır. Hedef: ~10 dk anlatım + ~5 dk canlı demo. Hazır ekran görüntüleri: `docs/ekran/` (açıklamalı liste orada).

## Slayt akışı
1. **Karavana** — Kutu oyunu cafe işletme sistemi. Enes Öztürk, Emre Alma. GitHub linki.
2. **Proje organizasyonu** — Enes ve Emre arasındaki iş bölümü, Ekim–Aralık takvimi.
3. **Problem** — Kafede oyun kopyaları sınırlı; popüler oyun için masalar bekliyor, kimin sırası olduğu
   kâğıtla/akılla takip ediliyor. Hesap = kişi başı giriş + yenilen içilen; stok ve personel takibi dağınık.
4. **Çözüm ve kapsam** — Masa panosu, oyun kataloğu ve müsait adet, adil bekleme sırası (seçim hakkı),
   sipariş ve stok, hesap/ödeme (nakit/kart), personel ve rol bazlı yetki, raporlar.
5. **Mimari** — React → Express API → PostgreSQL. "İş kuralları veritabanında": API her isteği personelin
   rolüne karşılık gelen DB rolüyle çalıştırır; yetkiyi uygulama değil veritabanı uygular. (ARCHITECTURE.md diyagramı)
6. **ER diyagramı** — 14 tablo (docs/ER.md); VIP Kulüp için bir yeni tablo (`vip_odeme`) ve varsayılanlı sütunlar (`vip_mi`, `vip_ozel`, `vip_kat`). Öne çıkanlar: oturum = hesap birimi; oturum_oyun ve siparis N:M köprüleri;
   ödeme 1:1; ayar tek satır.
7. **Normalizasyon ve anahtarlar** — 3NF; identity PK + doğal anahtarlara UNIQUE; türetilmiş değer saklanmaz
   (müsait adet, hesap toplamı); bilinçli anlık görüntüler (birim fiyat, giriş ücreti).
8. **Kısıtlar** — CHECK (telefon formatı, rol, ödeme türü, stok ≥ 0...), kısmi UNIQUE index'ler
   ("masada tek açık oturum", "masa başına tek aktif sıra kaydı"), tetikleyiciler (kapasite, sıra atlama, müsait kopya — satır kilidiyle, VIP kuralları).
9. **Bekleme sırası algoritması** — Her oyunun kendi sırası. Kopya iade → `sp_sirayi_ilerlet` → o oyunu bekleyen ilk masaya
   kopya ayrılır (SECIM_HAKKI); ayrılan kopyayı başkası alamaz ama diğer oyunlar serbest; 5 dk dolunca o oyunun sırasının sonuna. (Akış şeması)
10. **Prosedür / fonksiyon / view** — 17 / 13 / 17. Örnek: `sp_oturum_kapat` tek transaction'da oyunu iade eder,
   sırayı iptal eder, toplamı hesaplar, ödemeyi kaydeder, sırayı ilerletir.
11. **Yetki ve maskeleme** — docs/YETKI.md matrisi. Aynı müşteri: yönetici `05321234567`, garson `0532*****67`.
    Parolalar bcrypt; giriş rolü yalnızca doğrulama fonksiyonunu çalıştırabilir.
12. **Performans** — docs/PERFORMANS.md tablosu: 100k oturum / 400k sipariş; index'li vs index'siz (Seq Scan → Index Scan).
13. **Test** — 71 veritabanı + 12 API testi; her test temiz veritabanıyla (ayrı `karavana_test`; geliştirme verisi korunur); kurulumsuz PGlite ile de çalışır.
14. **Demo** (aşağıdaki akış)
15. **Kapanış** — Öğrenilenler, geliştirme fikirleri (rezervasyon, çoklu şube, VIP üyelik seviyeleri).

## Canlı demo akışı
Adım adım senaryo, hazırlık ve yedek plan: [`DEMO_SENARYO.md`](DEMO_SENARYO.md). SQL kısmı: [`SQL_ISTERLER.md`](SQL_ISTERLER.md) ve `db/demo/gosterim.sql`.

## Olası sorular
- *VIP kuralı neden uygulamada değil de tetikleyicide?* Uygulama, başka bir istemci veya elle yazılmış bir `INSERT` atlayabilir; tetikleyici hiçbirine izin vermez (yönetici dahil). `docs/YETKI.md` matrisinde son iki satır.
- *Neden müsait adet sütunu yok?* Türetilmiş değer; saklasaydık her iade/başlatmada senkron tutmak gerekirdi (güncelleme anomalisi).
- *Aynı anda iki garson son kopyayı başlatırsa?* Tetikleyici oyun satırını `FOR UPDATE` ile kilitler; ikinci işlem sırayı bekler ve "müsait kopya yok" alır.
- *Neden her işlem prosedürle?* Uygulama rolleri tablolara yazamaz; kural tek yerde (DB) olur, API veya başka bir istemci atlayamaz.
- *İşlemi kimin yaptığı nasıl biliniyor?* API transaction başında `app.personel_id` ayarlar; `fn_aktif_personel()` okur ve personelin aktif olduğunu doğrular.
