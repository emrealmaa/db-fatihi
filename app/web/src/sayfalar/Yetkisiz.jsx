// Rolün yetkisi olmayan sayfaya (menüden veya adres çubuğundan) girilmeye çalışılınca gösterilir
import { useEffect } from 'react';
import { useUygulama } from '../baglam.jsx';
import { ROL_ADI } from '../bicim.js';
import { Ikon } from '../bilesenler/ortak.jsx';

export default function Yetkisiz({ sayfa }) {
    const { personel, bildir } = useUygulama();

    useEffect(() => {
        const t = setTimeout(() => bildir(`Yetkisiz erişim engellendi: ${sayfa.ad}`, 'hata'));
        return () => clearTimeout(t);
    }, [sayfa, bildir]);

    return (
        <div className="durum durum-hata yetkisiz" role="alert">
            <Ikon ad="kilit" boyut={40} />
            <h1>Bu sayfaya erişim yetkiniz yok</h1>
            <span><b>{sayfa.ad}</b> için {ROL_ADI[sayfa.rol]} yetkisi gerekir. Şu anki rolünüz: {ROL_ADI[personel.rol]}.</span>
            <a className="dugme dugme-ana" href="#/masalar">Masalara dön</a>
        </div>
    );
}
