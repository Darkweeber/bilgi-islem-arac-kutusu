function Reset-BIYaziciKuyrugu {
    <#
    .SYNOPSIS
        Takılan yazdırma işlerini temizler: Spooler servisini durdurur, bekleyen
        işleri siler ve servisi yeniden başlatır.

    .DESCRIPTION
        "Yazıcı kuyruğunda takılı kaldı, hiçbir şey çıkmıyor" sorununun klasik çözümüdür.
        Yönetici yetkisi gerektirir. Servis, silme sırasında hata olsa bile yeniden başlatılır.

    .EXAMPLE
        Reset-BIYaziciKuyrugu

    .EXAMPLE
        Reset-BIYaziciKuyrugu -WhatIf
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
    [OutputType([pscustomobject])]
    param()

    if (-not (Test-BIYonetici)) {
        throw 'Bu işlem yönetici yetkisi gerektirir. PowerShell''i "Yönetici olarak çalıştır" ile açın.'
    }

    if (-not $PSCmdlet.ShouldProcess('Yazdırma biriktiricisi (Spooler)', 'Durdur, bekleyen işleri sil ve yeniden başlat')) {
        return
    }

    $klasor = Join-Path -Path $env:SystemRoot -ChildPath 'System32\spool\PRINTERS'
    $silinen = 0
    $silinemeyen = 0

    Stop-Service -Name Spooler -Force -ErrorAction Stop
    try {
        $dosyalar = @(Get-ChildItem -LiteralPath $klasor -File -ErrorAction SilentlyContinue)
        foreach ($dosya in $dosyalar) {
            try {
                Remove-Item -LiteralPath $dosya.FullName -Force -ErrorAction Stop
                $silinen++
            }
            catch {
                $silinemeyen++
                Write-Warning ("Silinemedi: {0} ({1})" -f $dosya.Name, $_.Exception.Message)
            }
        }
    }
    finally {
        Start-Service -Name Spooler -ErrorAction Stop
    }

    [pscustomobject]@{
        SilinenDosya     = $silinen
        SilinemeyenDosya = $silinemeyen
        ServisDurumu     = [string] (Get-Service -Name Spooler).Status
    }
}
