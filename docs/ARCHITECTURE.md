# Mimari

## Genel
```
Ön yüz (React/Vite) -> API (Node/Express) -> PostgreSQL 18
                         giris_app / garson_app / kasiyer_app / yonetici_app
```
İş mantığı veritabanındadır: prosedürler, tetikleyiciler, kısıtlar. API ince kalır.
Personel uygulamaya kendi kullanıcı adı/parolasıyla girer (`fn_personel_giris`); API o personelin
rolüne karşılık gelen veritabanı rolüyle bağlanır ve her transaction başında
`set_config('app.personel_id', ...)` ile işlemi yapan personeli bildirir.

## İş modeli (Karavana)
- Kişi başı sabit **giriş ücreti** (tüm masalarda aynı, `ayar` tablosunda). Masa açılırken oturuma kopyalanır.
- Hesap = kişi sayısı × giriş ücreti + siparişler − indirim. Oyun ve süre ücreti yoktur.
- Öğrenci indirimi: öğrenci başına giriş ücretinin `ayar.ogrenci_indirim_orani` kadarı (varsayılan %50). Oran ve öğrenci sayısı açılışta oturuma yazılır (`oturum.ogrenci_sayisi`, `ogrenci_orani`); `fn_hesap_detay` ayrı kalem olarak gösterir.
- Masa açılırken müşteri telefonla aranır; kayıtlı değilse aynı adımda kaydedilir (`ayar.kayit_zorunlu`).
- Her masa aynı anda tek oyun oynar. Ödeme nakit veya kart; hesap bölünmez.
- **VIP Kulüp (kat 3):** haftalık ücreti ödenmiş VIP üye (`fn_vip_aktif`) yalnızca VIP üyelerin oturabildiği kata (`ayar.vip_kat`) çıkar ve `oyun.vip_ozel`
  olan 10 ağır strateji oyununu oynayabilir. Standart müşteri bunların hiçbirini yapamaz: kural veritabanı tetikleyicisinde
  (`VIP_OYUN_YETKISIZ`, `VIP_KAT_YETKISIZ`), API ve arayüz yalnızca anlaşılır mesaja çevirir. Haftalık ücret
  (`ayar.vip_haftalik_ucret`, 10.000 TL) `sp_vip_uyelik_ode` ile kasada alınır; geçerli üyeden giriş ücreti alınmaz. `sp_musteri_vip` (yönetici) yalnızca
  VIP işaretini verir veya kaldırır, tek başına kata çıkarmaz.
- **Yemek:** `urun_kategori.mutfak` olan kategoriler kat 1 mutfağında hazırlanır; kat 2 ve 3'e yemek asansörüyle çıkar (simülasyon akışı: `docs/SIMULASYON.md`).

## Tablolar (14; VIP Kulüp ile `vip_odeme` eklendi, mevcut tablolara varsayılanlı sütunlar geldi)
| Tablo | Amaç |
|---|---|
| ayar | Tek satır: giriş ücreti, seçim süresi, kayıt zorunluluğu |
| kullanici | Müşteri (ad, telefon, isteğe bağlı e-posta, öğrenci mi) |
| personel | Garson/kasiyer/yönetici; bcrypt parola hash'i |
| kategori, oyun | Oyun kataloğu; `oyun.toplam_adet` fiziksel kopya sayısı |
| masa | Masa numarası ve kapasite |
| oturum | Masanın açılıp kapanana kadarki hesap birimi; giriş ücreti, indirim, açan personel |
| oturum_oyun | Hangi oturum hangi oyunu oynuyor/oynadı |
| bekleme | Oyun bekleyen masa kuyruğu |
| urun_kategori, urun | Menü; stok ve kritik stok seviyesi |
| siparis | Masa siparişleri (fiyat sipariş anında kopyalanır, siparişi alan personel) |
| odeme | Kapanan her oturumun tek ödemesi (nakit/kart, tutar, kasiyer) |
| vip_odeme | Haftalık VIP üyelik ödemeleri; her satır 7 günlük dönem |

Müsait adet saklanmaz, `fn_musait_adet` ile hesaplanır (tutarsızlık riski yok).

## Seçim hakkı akışı (her oyunun kendi sırası)
1. Masa istediği oyunun alınabilir kopyası yoksa `sp_bekleme_ekle(oturum, oyun)` ile **o oyunun** sırasına girer (`BEKLIYOR`).
   Müsait oyun için ve kişi sayısına uymayan oyun için sıraya girilemez.
2. Bir kopya boşalınca (`sp_oyun_bitir`, `sp_oturum_kapat`, sıradan çıkma) `sp_sirayi_ilerlet` çalışır: her oyun için,
   ayrılmamış boş kopya kaldıkça o oyunun sırasındaki ilk masaya `SECIM_HAKKI` verilir — kopya o masaya **ayrılır**.
3. Ayrılmış kopyayı başka masa alamaz (tetikleyici: müsait − ayrılan ≥ 1) — sıra atlanamaz. Diğer oyunlar serbesttir;
   bu sayede bir masanın beklemesi kafeyi kilitlemez.
4. Hak sahibi masa `sp_oyun_sec` ile ayrılan oyunu alır (`TAMAMLANDI`); başka bir oyun başlatırsa kaydı `IPTAL` olur ve kopya sıradakine geçer.
5. `sp_secim_suresi_doldur` (API zamanlayıcısı çağırır) süreyi (`ayar.secim_suresi_dk`, 5 dk) aşanı
   `ATLANDI` yapıp o oyunun sırasının sonuna ekler.

## Kısıtlar
- PK/FK: tüm tablolar. UNIQUE: müşteri e-posta/telefon, personel kullanıcı adı/telefon, masa_no, oyun/ürün/kategori adı, ödeme başına tek oturum.
- CHECK: telefon/e-posta/kullanıcı adı formatı, personel rolü, ödeme türü, adet/stok/fiyat ≥ 0, oyuncu aralığı, kapanış ≥ açılış, bekleme durumu, ayar tek satır.
- Kısmi UNIQUE index: masada tek açık oturum, oturumda tek aktif oyun, kuyrukta tek aktif kayıt.
- Tetikleyici (7): VIP oyun ve VIP kat kuralları (`trg_vip_oyun_kontrol` oturum_oyun, `trg_vip_bekleme_kontrol` bekleme, `trg_vip_kat_kontrol` oturum üzerinde); geçerli VIP üyeye ücretsiz giriş (`trg_vip_ucretsiz`); kişi ≤ masa kapasitesi; oyun başlarken oturum açık, oyun aktif, müsait kopya var, kopya sıradaki masaya ayrılmamış ve oyuncu sayısı uygun (satır kilidiyle yarış koşulu önlenir); kapanmış oturuma sipariş eklenemez.

## Fonksiyonlar, prosedürler, view'lar
- Fonksiyon (13): `fn_donem_ozeti`, `fn_aktif_personel`, `fn_musait_adet`, `fn_ayrilan_adet`, `fn_hesap_detay`, `fn_hesap_hesapla`, `fn_musteri_bul`, `fn_personel_giris`, `fn_telefon_maskele`, `fn_email_maskele`, `fn_ad_maskele`, `fn_oturum_vip_mi`, `fn_vip_aktif`
- Prosedür (17): `sp_musteri_kaydet`, `sp_oturum_ac`, `sp_sirayi_ilerlet`, `sp_bekleme_ekle`, `sp_bekleme_iptal`, `sp_oyun_baslat`, `sp_oyun_sec`, `sp_oyun_bitir`, `sp_secim_suresi_doldur`, `sp_siparis_ver`, `sp_siparis_iptal`, `sp_oturum_kapat`, `sp_personel_ekle`, `sp_personel_parola`, `sp_stok_ekle`, `sp_musteri_vip`, `sp_vip_uyelik_ode`
- View (17): `v_musait_oyunlar`, `v_masa_durumu`, `v_bekleme_sirasi`, `v_musteri_maskeli`, `v_menu`, `v_oturum_siparisleri`, `v_acik_hesaplar`, `v_gunluk_ciro`, `v_oyun_populerlik`, `v_personel_maskeli`, `v_personel_performans`, `v_kritik_stok`, `v_urun_satis`, `v_vip_oyun_kullanimi`, `v_kat_gelir`, `v_musteri_segment`, `v_vip_uyelik_gelir`

## Yetki ve maskeleme
| Rol | Yapabildiği |
|---|---|
| rol_giris | Yalnızca `fn_personel_giris` (hiçbir tablo/view okuyamaz) |
| rol_garson | Maskeli view'lar, menü, müşteri arama/kayıt, oturum/oyun/kuyruk/sipariş prosedürleri. Ham `kullanici`/`personel` yasak |
| rol_kasiyer | Garson + açık hesaplar, ciro, `sp_oturum_kapat` (ödeme), `sp_vip_uyelik_ode` (VIP ücreti), hesap fonksiyonları |
| rol_yonetici | Kasiyer + tüm tablolar (maskesiz), raporlar (VIP oyun kullanımı, kat geliri dahil), personel/stok yönetimi, `sp_musteri_vip` (VIP işareti) |

Login rolleri: `giris_app`, `garson_app`, `kasiyer_app`, `yonetici_app`. Prosedürler ve hesap fonksiyonları `SECURITY DEFINER` + sabit `search_path`. Not: PostgreSQL fonksiyon çalıştırma iznini çağıran role göre kontrol eder, bu yüzden view'daki maskeleme fonksiyonları ayrıca garsona açılmıştır.

## Sorgu performansı
Kısmi indexler: aktif oturum_oyun (müsait adet sayımı), açık oturum, bekleyen kuyruk, kapanmış oturum. Ek: `siparis(oturum_id)`, `siparis(personel_id)`, `oturum(kullanici_id)`, `odeme(zaman)`, `vip_odeme(kullanici_id, bitis)`, `vip_odeme(zaman)`. `EXPLAIN ANALYZE` kanıtları: `docs/PERFORMANS.md`.

## Testler
`db/tests/*.test.js` (node:test): kısıtlar, kuyruk akışı, hesap/ödeme, rol yetkileri, VIP kuralları. Her test temiz veritabanıyla başlar.
- `npm run db:test` — gerçek PostgreSQL; geliştirme verisini (`karavana`) korumak için ayrı `karavana_test` (`POSTGRES_TEST_DB`) kurulur
- `npm run db:test:lite` — kurulumsuz PGlite
