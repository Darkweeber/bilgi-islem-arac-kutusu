#Requires -Version 5.1
<#
.SYNOPSIS
    Bilgi İşlem Araç Kutusu — etkileşimli menü.

.DESCRIPTION
    BilgiIslem modülündeki araçları numaralı bir menüden çalıştırır. Çift tıklayarak
    başlatmak için aynı klasördeki Baslat.bat dosyasını kullanın.
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'

try {
    [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
}
catch {
    Write-Verbose 'Konsol kodlaması değiştirilemedi.'
}

Import-Module -Name (Join-Path -Path $PSScriptRoot -ChildPath 'BilgiIslem\BilgiIslem.psd1') -Force

$hedefDosyasi = Join-Path -Path $PSScriptRoot -ChildPath 'config\hedefler.json'
$kimlik = [System.Security.Principal.WindowsIdentity]::GetCurrent()
$yonetici = (New-Object -TypeName System.Security.Principal.WindowsPrincipal -ArgumentList $kimlik).IsInRole(
    [System.Security.Principal.WindowsBuiltInRole]::Administrator)

function Show-BIMenu {
    param([bool] $Yonetici)

    $yetki = 'Hayır'
    if ($Yonetici) { $yetki = 'Evet' }

    Clear-Host
    Write-Host '==============================================' -ForegroundColor DarkCyan
    Write-Host '          BİLGİ İŞLEM ARAÇ KUTUSU' -ForegroundColor Cyan
    Write-Host '==============================================' -ForegroundColor DarkCyan
    Write-Host ('Bilgisayar: {0}   Kullanıcı: {1}   Yönetici: {2}' -f $env:COMPUTERNAME, $env:USERNAME, $yetki) -ForegroundColor Gray
    Write-Host ''
    Write-Host '  1) Sistem bilgilerini göster'
    Write-Host '  2) Sistem raporunu HTML olarak masaüstüne kaydet'
    Write-Host '  3) Ağ bağlantı testi (config\hedefler.json)'
    Write-Host '  4) Yazıcı kuyruğunu sıfırla            [yönetici]'
    Write-Host '  5) 7 günden eski geçici dosyaları temizle'
    Write-Host ''
    Write-Host '  0) Çıkış'
    Write-Host ''
}

do {
    Show-BIMenu -Yonetici $yonetici
    $secim = (Read-Host -Prompt 'Seçiminiz').Trim()

    try {
        switch ($secim) {
            '1' {
                $rapor = Get-BISistemRaporu
                $rapor | Select-Object -Property * -ExcludeProperty Diskler | Format-List | Out-Host
                Write-Host 'Diskler' -ForegroundColor Cyan
                $rapor.Diskler | Format-Table -Property Surucu, Etiket, Boyut, Bos, DolulukYuzde, Uyari -AutoSize | Out-Host
            }
            '2' {
                $masaustu = [Environment]::GetFolderPath('Desktop')
                $dosyaAdi = 'SistemRaporu_{0}_{1}.html' -f $env:COMPUTERNAME, (Get-Date).ToString('yyyyMMdd_HHmm')
                $yol = Join-Path -Path $masaustu -ChildPath $dosyaAdi
                Get-BISistemRaporu | ConvertTo-BIHtmlRapor | Set-Content -LiteralPath $yol -Encoding UTF8
                Write-Host "Rapor kaydedildi: $yol" -ForegroundColor Green
                Invoke-Item -LiteralPath $yol
            }
            '3' {
                Write-Host 'Test ediliyor...' -ForegroundColor Gray
                Test-BIAgBaglantisi -YapilandirmaDosyasi $hedefDosyasi |
                    Format-Table -Property Ad, Sunucu, Port, Yontem, Durum, SureMs, Hata -AutoSize |
                    Out-Host
            }
            '4' {
                Reset-BIYaziciKuyrugu | Format-List | Out-Host
            }
            '5' {
                Clear-BIGeciciDosya -GunSayisi 7 | Format-List | Out-Host
            }
            '0' { }
            default {
                Write-Host 'Geçersiz seçim.' -ForegroundColor Yellow
            }
        }
    }
    catch {
        Write-Host ('Hata: {0}' -f $_.Exception.Message) -ForegroundColor Red
    }

    if ($secim -ne '0') {
        $null = Read-Host -Prompt 'Menüye dönmek için Enter''a basın'
    }
} while ($secim -ne '0')
