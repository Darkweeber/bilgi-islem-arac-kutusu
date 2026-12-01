function Test-BIAgBaglantisi {
    <#
    .SYNOPSIS
        Sunuculara ping veya TCP port bağlantısı ile erişilebilirliği test eder.

    .DESCRIPTION
        "sunucu" biçimindeki hedefler ping (ICMP) ile, "sunucu:port" biçimindekiler TCP
        bağlantısı kurularak test edilir. Hedefler parametreyle ya da JSON yapılandırma
        dosyasıyla verilebilir.

    .PARAMETER Hedef
        Test edilecek hedef(ler). Örnek: 'hbys.hastane.local:443', '10.0.0.1'

    .PARAMETER YapilandirmaDosyasi
        { "hedefler": [ { "ad": "...", "hedef": "sunucu:port" } ] } biçiminde JSON dosyası.

    .PARAMETER ZamanAsimiMs
        Her hedef için en fazla bekleme süresi (milisaniye).

    .EXAMPLE
        Test-BIAgBaglantisi -Hedef 'hbys.hastane.local:443', 'db.hastane.local:1521', '10.0.0.1'

    .EXAMPLE
        Test-BIAgBaglantisi -YapilandirmaDosyasi .\config\hedefler.json | Format-Table -AutoSize
    #>
    [CmdletBinding(DefaultParameterSetName = 'Hedef')]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline, ParameterSetName = 'Hedef')]
        [ValidateNotNullOrEmpty()]
        [string[]] $Hedef,

        [Parameter(Mandatory, ParameterSetName = 'Dosya')]
        [ValidateScript({ Test-Path -LiteralPath $_ -PathType Leaf })]
        [string] $YapilandirmaDosyasi,

        [ValidateRange(100, 60000)]
        [int] $ZamanAsimiMs = 2000
    )

    begin {
        $dosyaHedefleri = @()
        if ($PSCmdlet.ParameterSetName -eq 'Dosya') {
            $yapilandirma = Get-Content -LiteralPath $YapilandirmaDosyasi -Raw -Encoding UTF8 | ConvertFrom-Json
            $liste = $yapilandirma.PSObject.Properties['hedefler']
            if ($null -eq $liste) {
                throw "Yapılandırma dosyasında 'hedefler' listesi bulunamadı: $YapilandirmaDosyasi"
            }

            $dosyaHedefleri = foreach ($oge in @($liste.Value)) {
                $hedefOzelligi = $oge.PSObject.Properties['hedef']
                if ($null -eq $hedefOzelligi -or -not $hedefOzelligi.Value) {
                    Write-Warning "'hedef' alanı olmayan bir kayıt atlandı."
                    continue
                }
                $adOzelligi = $oge.PSObject.Properties['ad']
                $ad = [string] $hedefOzelligi.Value
                if ($null -ne $adOzelligi -and $adOzelligi.Value) { $ad = [string] $adOzelligi.Value }

                [pscustomobject]@{ Ad = $ad; Hedef = [string] $hedefOzelligi.Value }
            }
        }
    }

    process {
        if ($PSCmdlet.ParameterSetName -eq 'Dosya') {
            $girdiler = @($dosyaHedefleri)
        }
        else {
            $girdiler = foreach ($h in $Hedef) { [pscustomobject]@{ Ad = $h; Hedef = $h } }
        }

        foreach ($girdi in $girdiler) {
            try {
                $ayrik = ConvertFrom-BIHedef -Hedef $girdi.Hedef
            }
            catch {
                Write-Error -Message $_.Exception.Message -TargetObject $girdi.Hedef
                continue
            }

            $basarili = $false
            $hata = $null
            $yontem = 'Ping'
            if ($null -ne $ayrik.Port) { $yontem = 'TCP' }

            $kronometre = [System.Diagnostics.Stopwatch]::StartNew()
            try {
                if ($yontem -eq 'TCP') {
                    $istemci = New-Object -TypeName System.Net.Sockets.TcpClient
                    try {
                        $gorev = $istemci.ConnectAsync($ayrik.Sunucu, [int] $ayrik.Port)
                        if ($gorev.Wait($ZamanAsimiMs)) {
                            $basarili = $istemci.Connected
                        }
                        else {
                            $hata = 'Zaman aşımı'
                        }
                    }
                    finally {
                        $istemci.Close()
                    }
                }
                else {
                    $ping = New-Object -TypeName System.Net.NetworkInformation.Ping
                    try {
                        $yanit = $ping.Send($ayrik.Sunucu, $ZamanAsimiMs)
                        $basarili = ($yanit.Status -eq [System.Net.NetworkInformation.IPStatus]::Success)
                        if (-not $basarili) { $hata = [string] $yanit.Status }
                    }
                    finally {
                        $ping.Dispose()
                    }
                }
            }
            catch {
                $hata = $_.Exception.GetBaseException().Message
            }
            $kronometre.Stop()

            $durum = 'Erişilemiyor'
            if ($basarili) { $durum = 'Erişilebilir' }

            [pscustomobject]@{
                PSTypeName = 'BilgiIslem.AgTestSonucu'
                Ad         = $girdi.Ad
                Sunucu     = $ayrik.Sunucu
                Port       = $ayrik.Port
                Yontem     = $yontem
                Durum      = $durum
                Basarili   = $basarili
                SureMs     = $kronometre.ElapsedMilliseconds
                Hata       = $hata
            }
        }
    }
}
