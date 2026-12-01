function Clear-BIGeciciDosya {
    <#
    .SYNOPSIS
        Geçici klasörlerdeki belirli günden eski dosyaları siler ve kazanılan alanı raporlar.

    .DESCRIPTION
        Varsayılan olarak kullanıcının %TEMP% klasörü ile Windows\Temp taranır. Kullanımda olan
        dosyalar atlanır. -WhatIf ile önce neyin silineceğini görebilirsiniz.

    .PARAMETER GunSayisi
        Bu kadar günden daha eski (son değişiklik tarihine göre) dosyalar silinir.

    .PARAMETER Yol
        Taranacak klasör(ler).

    .EXAMPLE
        Clear-BIGeciciDosya -WhatIf

    .EXAMPLE
        Clear-BIGeciciDosya -GunSayisi 30 -Yol 'D:\HBYS\Loglar'
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium')]
    [OutputType([pscustomobject])]
    param(
        [ValidateRange(0, 3650)]
        [int] $GunSayisi = 7,

        [ValidateNotNullOrEmpty()]
        [string[]] $Yol = @($env:TEMP, (Join-Path -Path $env:SystemRoot -ChildPath 'Temp'))
    )

    $sinir = (Get-Date).AddDays(-$GunSayisi)
    $silinen = 0
    $atlanan = 0
    [long] $kazanilan = 0

    foreach ($klasor in $Yol) {
        if (-not (Test-Path -LiteralPath $klasor -PathType Container)) {
            Write-Verbose "Klasör bulunamadı, atlanıyor: $klasor"
            continue
        }

        $dosyalar = @(
            Get-ChildItem -LiteralPath $klasor -File -Recurse -Force -ErrorAction SilentlyContinue |
                Where-Object { $_.LastWriteTime -lt $sinir }
        )

        foreach ($dosya in $dosyalar) {
            if (-not $PSCmdlet.ShouldProcess($dosya.FullName, 'Sil')) { continue }

            $boyut = [long] $dosya.Length
            try {
                Remove-Item -LiteralPath $dosya.FullName -Force -ErrorAction Stop
                $silinen++
                $kazanilan += $boyut
            }
            catch {
                $atlanan++
                Write-Verbose ("Atlandı (kullanımda olabilir): {0}" -f $dosya.FullName)
            }
        }
    }

    [pscustomobject]@{
        SilinenDosya  = $silinen
        AtlananDosya  = $atlanan
        KazanilanAlan = Format-BIBoyut -Bayt $kazanilan
        KazanilanBayt = $kazanilan
        GunSayisi     = $GunSayisi
    }
}
