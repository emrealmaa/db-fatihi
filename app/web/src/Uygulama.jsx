// Kabuk: giriş kontrolü, role göre menü ve basit hash yönlendirme (#/masalar gibi)
import { useEffect, useState } from 'react';
import { useUygulama } from './baglam.jsx';
import { ROL_ADI } from './bicim.js';
import { Ikon } from './bilesenler/ortak.jsx';
import Giris from './sayfalar/Giris.jsx';
import Masalar from './sayfalar/Masalar.jsx';
import Oyunlar from './sayfalar/Oyunlar.jsx';
import Bekleme from './sayfalar/Bekleme.jsx';
import Kasa from './sayfalar/Kasa.jsx';
import Raporlar from './sayfalar/Raporlar.jsx';
import Yonetim from './sayfalar/Yonetim.jsx';
import Simulasyon from './sayfalar/Simulasyon.jsx';
import Yetkisiz from './sayfalar/Yetkisiz.jsx';

const SAYFALAR = [
    { yol: 'masalar', ad: 'Masalar', rol: 'GARSON', bilesen: Masalar },
    { yol: 'bekleme', ad: 'Bekleme sırası', rol: 'GARSON', bilesen: Bekleme },
    { yol: 'oyunlar', ad: 'Oyunlar', rol: 'GARSON', bilesen: Oyunlar },
    { yol: 'kasa', ad: 'Kasa', rol: 'KASIYER', bilesen: Kasa },
    { yol: 'raporlar', ad: 'Raporlar', rol: 'YONETICI', bilesen: Raporlar },
    { yol: 'yonetim', ad: 'Yönetim', rol: 'YONETICI', bilesen: Yonetim },
    { yol: 'simulasyon', ad: 'Simülasyon', rol: 'YONETICI', bilesen: Simulasyon, tamEkran: true },
];

function useHash() {
    const oku = () => window.location.hash.replace(/^#\/?/, '');
    const [hash, setHash] = useState(oku);
    useEffect(() => {
        const f = () => setHash(oku());
        window.addEventListener('hashchange', f);
        return () => window.removeEventListener('hashchange', f);
    }, []);
    return hash;
}

export default function Uygulama() {
    const { personel, cikis, yetkili } = useUygulama();
    const hash = useHash();
    const [menuAcik, setMenuAcik] = useState(false);

    if (!personel) return <Giris />;

    const [istenen, ...parametreler] = hash.split('/');
    const yol = istenen === 'admin' ? 'yonetim' : istenen;   // #/admin de yönetim sayfasıdır
    const sayfa = SAYFALAR.find((s) => s.yol === yol) || SAYFALAR[0];
    // Asıl engel API'de ve veritabanında; burada yetkisiz sayfa hiç yüklenmez, yerine açık bir uyarı gösterilir
    const izinli = yetkili(sayfa.rol);
    const Sayfa = sayfa.bilesen;

    // Sonraki personel, öncekinin kaldığı (belki yetkisiz olduğu) sayfada başlamasın
    const cikisYap = () => { window.location.hash = ''; cikis(); };

    return (
        <div className="kabuk">
            <header className="ust-cubuk">
                <a className="marka" href="#/masalar">
                    <img src="/karavana.svg" alt="" width="32" height="32" />
                    <span>Karavana</span>
                </a>
                <button className="dugme-ikon menu-dugme" onClick={() => setMenuAcik((m) => !m)}
                        aria-expanded={menuAcik} aria-label={menuAcik ? 'Menüyü kapat' : 'Menüyü aç'}>
                    <Ikon ad={menuAcik ? 'kapat' : 'menu'} boyut={22} />
                </button>
                <nav className={`ana-menu ${menuAcik ? 'acik' : ''}`} onClick={() => setMenuAcik(false)}>
                    {SAYFALAR.map((s) => (
                        <a key={s.yol} href={`#/${s.yol}`}
                           className={`${s === sayfa ? 'secili' : ''} ${yetkili(s.rol) ? '' : 'kilitli'}`}
                           title={yetkili(s.rol) ? undefined : `${ROL_ADI[s.rol]} yetkisi gerekir`}
                           aria-current={s === sayfa ? 'page' : undefined}>
                            {s.ad}{!yetkili(s.rol) && <Ikon ad="kilit" boyut={14} />}
                        </a>
                    ))}
                </nav>
                <div className="kullanici">
                    <span className="kullanici-ad">{personel.ad} <small className="soluk">{ROL_ADI[personel.rol]}</small></span>
                    <button className="dugme dugme-hafif dugme-kucuk cikis-dugme" onClick={cikisYap}>
                        <Ikon ad="cikis" boyut={16} /> Çıkış
                    </button>
                </div>
            </header>
            <main className={izinli && sayfa.tamEkran ? 'icerik-tam' : 'icerik'}>
                {izinli ? <Sayfa parametreler={parametreler} /> : <Yetkisiz key={sayfa.yol} sayfa={sayfa} />}
            </main>
        </div>
    );
}
