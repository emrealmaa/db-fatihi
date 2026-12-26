# ER diyagramı

GitHub bu diyagramı otomatik çizer (Mermaid). Sunum için görsel: GitHub'da dosyayı açıp diyagramı
dışa aktarın veya <https://mermaid.live> üzerine yapıştırın.

```mermaid
erDiagram
    AYAR {
        boolean id PK "tek satır (CHECK id)"
        numeric giris_ucreti "kişi başı"
        smallint secim_suresi_dk
        boolean kayit_zorunlu
        numeric ogrenci_indirim_orani "0-1"
        smallint vip_kat "yalnızca VIP üyelerin oturduğu kat (3)"
        numeric vip_haftalik_ucret "varsayılan 10.000"
    }
    KULLANICI {
        bigint id PK
        varchar ad
        varchar soyad
        varchar telefon UK "05XXXXXXXXX"
        varchar email UK "isteğe bağlı"
        date dogum_tarihi
        boolean ogrenci
        timestamptz uyelik_tarihi
        boolean vip_mi "VIP Kulüp üyesi"
        date vip_baslangic "yalnızca VIP ise dolu"
    }
    PERSONEL {
        int id PK
        varchar ad
        varchar soyad
        varchar telefon UK
        varchar email
        varchar rol "GARSON|KASIYER|YONETICI"
        varchar kullanici_adi UK
        text parola_hash "bcrypt"
        date ise_baslama
        boolean aktif
    }
    KATEGORI {
        smallint id PK
        varchar ad UK
    }
    OYUN {
        int id PK
        varchar ad UK
        smallint kategori_id FK
        smallint min_oyuncu
        smallint max_oyuncu
        smallint sure_dk
        smallint zorluk "1-5"
        smallint talep "1-10"
        int toplam_adet "fiziksel kopya"
        boolean aktif
        boolean vip_ozel "yalnızca VIP üyeler oynayabilir"
    }
    MASA {
        smallint id PK
        smallint masa_no UK
        smallint kapasite
        smallint kat "1-3"
    }
    OTURUM {
        bigint id PK
        smallint masa_id FK
        bigint kullanici_id FK "NULL: kayıtsız"
        int personel_id FK "açan"
        smallint kisi_sayisi
        numeric giris_ucreti "açılıştaki ücret"
        smallint ogrenci_sayisi
        numeric ogrenci_orani "açılıştaki oran"
        numeric indirim_tutari
        boolean vip_uyelik "açılışta geçerli üyelik (ücretsiz giriş)"
        timestamptz acilis
        timestamptz kapanis "NULL: açık"
    }
    OTURUM_OYUN {
        bigint id PK
        bigint oturum_id FK
        int oyun_id FK
        timestamptz baslangic
        timestamptz bitis "NULL: oynanıyor"
    }
    BEKLEME {
        bigint id PK
        bigint oturum_id FK
        int oyun_id FK
        varchar durum "BEKLIYOR|SECIM_HAKKI|..."
        timestamptz olusturma
        timestamptz secim_hakki_zamani
    }
    URUN_KATEGORI {
        smallint id PK
        varchar ad UK
        smallint sira
        boolean mutfak "kat 1 mutfağında hazırlanır (yemek)"
    }
    URUN {
        int id PK
        smallint kategori_id FK
        varchar ad UK
        numeric fiyat
        int stok
        int kritik_stok
        boolean aktif
    }
    SIPARIS {
        bigint id PK
        bigint oturum_id FK
        int urun_id FK
        int personel_id FK "alan"
        int adet
        numeric birim_fiyat "sipariş anındaki"
        timestamptz zaman
    }
    ODEME {
        bigint id PK
        bigint oturum_id FK,UK "hesap bölünmez"
        int personel_id FK "kasiyer"
        varchar tur "NAKIT|KART"
        numeric tutar
        timestamptz zaman
    }

    VIP_ODEME {
        bigint id PK
        bigint kullanici_id FK
        int personel_id FK "ödemeyi alan"
        date baslangic
        date bitis "başlangıç + 6 gün"
        numeric tutar
        varchar tur "NAKIT|KART|GECIS"
        timestamptz zaman
    }

    KATEGORI      ||--o{ OYUN          : "sınıflar"
    MASA          ||--o{ OTURUM        : "ağırlar"
    KULLANICI     |o--o{ OTURUM        : "açtırır"
    PERSONEL      ||--o{ OTURUM        : "açar"
    OTURUM        ||--o{ OTURUM_OYUN   : "oynar"
    OYUN          ||--o{ OTURUM_OYUN   : "oynanır"
    OTURUM        ||--o{ BEKLEME       : "sıraya girer"
    URUN_KATEGORI ||--o{ URUN          : "sınıflar"
    OTURUM        ||--o{ SIPARIS       : "içerir"
    URUN          ||--o{ SIPARIS       : "sipariş edilir"
    PERSONEL      ||--o{ SIPARIS       : "alır"
    OTURUM        ||--o| ODEME         : "ödenir"
    PERSONEL      ||--o{ ODEME         : "tahsil eder"
    OYUN          ||--o{ BEKLEME       : "beklenir"
    KULLANICI     ||--o{ VIP_ODEME     : "öder"
    PERSONEL      ||--o{ VIP_ODEME     : "tahsil eder"
```

## İlişkiler
| İlişki | Kardinalite | Not |
|---|---|---|
| masa – oturum | 1 : N | Aynı anda en fazla 1 açık oturum (kısmi UNIQUE `uq_oturum_masa_acik`) |
| kullanici – oturum | 0..1 : N | Kayıt zorunluysa prosedür boş geçmeye izin vermez (`ayar.kayit_zorunlu`) |
| oturum – oyun | N : M (`oturum_oyun`) | Bir oturumda aynı anda tek aktif oyun (`uq_oturum_oyun_aktif`) |
| oturum – urun | N : M (`siparis`) | Fiyat sipariş anında kopyalanır (tarihsel doğruluk) |
| oturum – bekleme | 1 : N | Bir oturumun aynı anda tek aktif sıra kaydı (`uq_bekleme_oturum_aktif`) |
| oturum – odeme | 1 : 0..1 | `uq_odeme_oturum`; hesap bölünmez |
| personel – oturum/siparis/odeme | 1 : N | İşlemi yapan personel `fn_aktif_personel()` ile yazılır |
| oyun – bekleme | 1 : N | Her oyunun kendi sırası vardır |
| kullanici – vip_odeme | 1 : N | Her satır bir haftalık üyelik; aynı başlangıç günü iki kez ödenemez (`uq_vip_odeme_donem`) |
| kullanici (VIP) – oturum / oyun | – | Ayrı ilişki tablosu yok: geçerli üyelik (`fn_vip_aktif`), `oyun.vip_ozel` ve `masa.kat = ayar.vip_kat` bayraklarıyla tetikleyici denetler (`trg_vip_oyun_kontrol`, `trg_vip_kat_kontrol`) |
