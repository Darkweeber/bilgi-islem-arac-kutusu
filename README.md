# 🧰 Bilgi İşlem Araç Kutusu

[![CI](https://github.com/Darkweeber/bilgi-islem-arac-kutusu/actions/workflows/ci.yml/badge.svg)](https://github.com/Darkweeber/bilgi-islem-arac-kutusu/actions/workflows/ci.yml)
![PowerShell](https://img.shields.io/badge/PowerShell-5.1%20%7C%207%2B-5391FE?logo=powershell&logoColor=white)
![Platform](https://img.shields.io/badge/platform-Windows-0078D4?logo=windows&logoColor=white)
[![Lisans: MIT](https://img.shields.io/badge/lisans-MIT-green.svg)](LICENSE)

Hastane **Bilgi İşlem** birimlerinde her gün tekrar eden işleri tek menüden yapan PowerShell modülü:
bilgisayarın envanter raporu, sunuculara erişim testi, takılan yazıcı kuyruğunu sıfırlama ve geçici dosya temizliği.

```
==============================================
          BİLGİ İŞLEM ARAÇ KUTUSU
==============================================
Bilgisayar: PC-ACIL-01   Kullanıcı: bilgiislem   Yönetici: Evet

  1) Sistem bilgilerini göster
  2) Sistem raporunu HTML olarak masaüstüne kaydet
  3) Ağ bağlantı testi (config\hedefler.json)
  4) Yazıcı kuyruğunu sıfırla            [yönetici]
  5) 7 günden eski geçici dosyaları temizle

  0) Çıkış
```

## ✨ Özellikler

| Komut | Ne yapar? |
|-------|-----------|
| `Get-BISistemRaporu` | Bilgisayar adı, kullanıcı, üretici/model, **seri no**, işletim sistemi, çalışma süresi, işlemci, bellek, IP/MAC ve disk doluluğunu toplar. Uzak bilgisayarlarda da çalışır (WinRM). |
| `ConvertTo-BIHtmlRapor` | Raporu yazdırılabilir tek dosyalık HTML'e çevirir; %90 üzeri dolu diskleri kırmızıyla vurgular. |
| `Test-BIAgBaglantisi` | `sunucu` için ping, `sunucu:port` için TCP bağlantı testi yapar; süreyi ve hata nedenini raporlar. |
| `Reset-BIYaziciKuyrugu` | Spooler servisini durdurur, takılan işleri siler, servisi yeniden başlatır. |
| `Clear-BIGeciciDosya` | `%TEMP%` ve `Windows\Temp` içindeki eski dosyaları siler, kazanılan alanı raporlar. |

- Windows PowerShell **5.1** ve PowerShell **7+** ile uyumlu, ek modül gerektirmez
- Değişiklik yapan komutlar `-WhatIf` / `-Confirm` destekler
- Her komutun `Get-Help` ile görülebilen Türkçe yardımı vardır
- Pester testleri ve PSScriptAnalyzer her push'ta GitHub Actions'ta iki PowerShell sürümüyle çalışır

## 🚀 Kurulum ve kullanım

### Menü ile (en kolay)

1. Depoyu [ZIP olarak indirin](https://github.com/Darkweeber/bilgi-islem-arac-kutusu/archive/refs/heads/main.zip) ve bir klasöre çıkarın.
2. `Baslat.bat` dosyasına çift tıklayın.
   Yazıcı kuyruğu gibi yönetici gerektiren işlemler için **sağ tık → Yönetici olarak çalıştır**.

> İnternetten indirilen dosyalar Windows tarafından engellenmişse bir kez şunu çalıştırın:
> `Get-ChildItem -Recurse | Unblock-File`

### Modül olarak

```powershell
Import-Module .\BilgiIslem\BilgiIslem.psd1

# Yerel bilgisayarın raporu
Get-BISistemRaporu

# Birden fazla bilgisayarın seri numarası ve belleği
'PC-ACIL-01', 'PC-POLIKLINIK-07' | Get-BISistemRaporu |
    Select-Object BilgisayarAdi, Model, SeriNo, BellekToplam

# HTML rapor
Get-BISistemRaporu | ConvertTo-BIHtmlRapor | Set-Content .\rapor.html -Encoding UTF8

# Ağ testi
Test-BIAgBaglantisi -Hedef 'hbys.hastane.local:443', 'db.hastane.local:1521', '192.168.1.1'

# Önce ne silineceğini gör, sonra temizle
Clear-BIGeciciDosya -WhatIf
Clear-BIGeciciDosya -GunSayisi 30 -Yol 'D:\HBYS\Loglar'

# Yazıcı kuyruğu (yönetici)
Reset-BIYaziciKuyrugu
```

Örnek ağ testi çıktısı (temsili):

```
Ad                     Sunucu             Port Yontem Durum        SureMs Hata
--                     ------             ---- ------ -----        ------ ----
HBYS uygulama sunucusu hbys.hastane.local  443 TCP    Erişilebilir     12
HBYS veritabanı        db.hastane.local   1521 TCP    Erişilemiyor   2003 Zaman aşımı
Varsayılan ağ geçidi   192.168.1.1             Ping   Erişilebilir      1
```

## ⚙️ Yapılandırma

Menüdeki ağ testi `config/hedefler.json` dosyasını kullanır. Kendi sunucularınızı yazın:

```json
{
  "hedefler": [
    { "ad": "HBYS uygulama sunucusu", "hedef": "hbys.hastane.local:443" },
    { "ad": "HBYS veritabanı",        "hedef": "db.hastane.local:1521" },
    { "ad": "Varsayılan ağ geçidi",   "hedef": "192.168.1.1" }
  ]
}
```

## 🧪 Geliştirme

```powershell
Install-Module Pester -MinimumVersion 5.5.0 -Scope CurrentUser
Invoke-Pester ./tests -Output Detailed

Install-Module PSScriptAnalyzer -Scope CurrentUser
Invoke-ScriptAnalyzer ./BilgiIslem -Recurse -Settings ./PSScriptAnalyzerSettings.psd1
```

```
.
├── Baslat.bat                  # Çift tıklayarak menüyü açar
├── BilgiIslem.ps1              # Etkileşimli menü
├── BilgiIslem/                 # PowerShell modülü
│   ├── BilgiIslem.psd1
│   ├── BilgiIslem.psm1
│   ├── Public/                 # Dışa aktarılan komutlar
│   └── Private/                # Yardımcı fonksiyonlar
├── config/hedefler.json        # Ağ testi hedefleri
└── tests/BilgiIslem.Tests.ps1  # Pester testleri
```

## 📄 Lisans

[MIT](LICENSE) © Berat Çağlar
