function ConvertTo-BIHtmlRapor {
    <#
    .SYNOPSIS
        Get-BISistemRaporu çıktısını tek dosyalık, yazdırılabilir bir HTML sayfasına dönüştürür.

    .DESCRIPTION
        Birden fazla rapor verilirse hepsi aynı sayfada ayrı bölümler olarak gösterilir.
        Tüm değerler HTML olarak kodlanır; doluluğu %90 ve üzeri olan diskler vurgulanır.

    .EXAMPLE
        Get-BISistemRaporu | ConvertTo-BIHtmlRapor | Set-Content -Path .\rapor.html -Encoding UTF8
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory, ValueFromPipeline)]
        [psobject[]] $Rapor
    )

    begin {
        $alanlar = [ordered]@{
            BilgisayarAdi  = 'Bilgisayar adı'
            Alan           = 'Etki alanı / çalışma grubu'
            KullaniciAdi   = 'Oturum açan kullanıcı'
            Uretici        = 'Üretici'
            Model          = 'Model'
            SeriNo         = 'Seri numarası'
            IsletimSistemi = 'İşletim sistemi'
            Surum          = 'Sürüm'
            Mimari         = 'Mimari'
            SonAcilis      = 'Son açılış'
            CalismaSuresi  = 'Çalışma süresi'
            Islemci        = 'İşlemci'
            CekirdekSayisi = 'Çekirdek'
            BellekToplam   = 'Toplam bellek'
            BellekBos      = 'Boş bellek'
            IPAdresleri    = 'IPv4 adresleri'
            MACAdresleri   = 'MAC adresleri'
        }

        $kodla = {
            param($Deger)
            if ($null -eq $Deger) { return '' }
            if ($Deger -is [datetime]) { $Deger = $Deger.ToString('dd.MM.yyyy HH:mm') }
            elseif ($Deger -is [System.Collections.IEnumerable] -and $Deger -isnot [string]) { $Deger = @($Deger) -join ', ' }
            [System.Net.WebUtility]::HtmlEncode([string] $Deger)
        }

        $bolumler = New-Object -TypeName System.Collections.Generic.List[string]
    }

    process {
        foreach ($r in $Rapor) {
            $satirlar = New-Object -TypeName System.Text.StringBuilder

            foreach ($anahtar in $alanlar.Keys) {
                $ozellik = $r.PSObject.Properties[$anahtar]
                if ($null -eq $ozellik) { continue }
                [void] $satirlar.AppendFormat('<tr><th>{0}</th><td>{1}</td></tr>', (& $kodla $alanlar[$anahtar]), (& $kodla $ozellik.Value))
                [void] $satirlar.AppendLine()
            }

            $diskTablosu = ''
            $diskOzelligi = $r.PSObject.Properties['Diskler']
            if ($null -ne $diskOzelligi -and $null -ne $diskOzelligi.Value) {
                $diskSatirlari = New-Object -TypeName System.Text.StringBuilder
                foreach ($disk in @($diskOzelligi.Value)) {
                    $sinif = ''
                    $uyari = $disk.PSObject.Properties['Uyari']
                    if ($null -ne $uyari -and $uyari.Value) { $sinif = ' class="uyari"' }

                    $hucreler = foreach ($ad in 'Surucu', 'Etiket', 'Boyut', 'Bos', 'DolulukYuzde') {
                        $p = $disk.PSObject.Properties[$ad]
                        $deger = ''
                        if ($null -ne $p) { $deger = $p.Value }
                        if ($ad -eq 'DolulukYuzde' -and $deger -ne '') { $deger = '%' + $deger }
                        '<td>' + (& $kodla $deger) + '</td>'
                    }
                    [void] $diskSatirlari.AppendLine('<tr' + $sinif + '>' + ($hucreler -join '') + '</tr>')
                }

                $diskTablosu = @"
<h3>Diskler</h3>
<table class="disk">
<thead><tr><th>Sürücü</th><th>Etiket</th><th>Boyut</th><th>Boş</th><th>Doluluk</th></tr></thead>
<tbody>
$($diskSatirlari.ToString())</tbody>
</table>
"@
            }

            $baslikOzelligi = $r.PSObject.Properties['BilgisayarAdi']
            $baslik = 'Bilgisayar'
            if ($null -ne $baslikOzelligi -and $baslikOzelligi.Value) { $baslik = $baslikOzelligi.Value }

            $bolumler.Add(@"
<section>
<h2>$(& $kodla $baslik)</h2>
<table>
$($satirlar.ToString())</table>
$diskTablosu
</section>
"@)
        }
    }

    end {
        $tarih = (Get-Date).ToString('dd.MM.yyyy HH:mm')
        @"
<!DOCTYPE html>
<html lang="tr">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Sistem Raporu</title>
<style>
  body { font-family: 'Segoe UI', Tahoma, sans-serif; color: #1f2937; margin: 32px; }
  h1 { font-size: 22px; margin: 0 0 4px; }
  .alt { color: #6b7280; margin: 0 0 24px; font-size: 13px; }
  section { border: 1px solid #e5e7eb; border-radius: 8px; padding: 16px 20px; margin-bottom: 24px; page-break-inside: avoid; }
  h2 { font-size: 18px; margin: 0 0 12px; color: #0f4c81; }
  h3 { font-size: 15px; margin: 18px 0 8px; }
  table { border-collapse: collapse; width: 100%; font-size: 14px; }
  th, td { text-align: left; padding: 6px 10px; border-bottom: 1px solid #f1f5f9; vertical-align: top; }
  th { width: 240px; color: #4b5563; font-weight: 600; }
  table.disk th { width: auto; background: #f8fafc; }
  tr.uyari td { background: #fef2f2; color: #b91c1c; font-weight: 600; }
  @media print { body { margin: 0; } }
</style>
</head>
<body>
<h1>Sistem Raporu</h1>
<p class="alt">Oluşturulma: $tarih &middot; Bilgi İşlem Araç Kutusu</p>
$($bolumler -join [Environment]::NewLine)
</body>
</html>
"@
    }
}
