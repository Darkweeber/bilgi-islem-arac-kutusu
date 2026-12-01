function ConvertFrom-BIHedef {
    <#
    .SYNOPSIS
        "sunucu" ya da "sunucu:port" biçimindeki hedefi sunucu ve port olarak ayırır.
    .NOTES
        Birden fazla ':' içeren değerler (IPv6 adresleri) port içermeyen sunucu olarak kabul edilir.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory, ValueFromPipeline)]
        [ValidateNotNullOrEmpty()]
        [string] $Hedef
    )

    process {
        $metin = $Hedef.Trim()

        if ($metin -eq '' -or $metin -match '\s' -or $metin.StartsWith(':')) {
            throw "Geçersiz hedef: '$Hedef'."
        }

        $sunucu = $metin
        $port = $null

        if ($metin -match '^(?<sunucu>[^:]+):(?<port>[^:]*)$') {
            $sunucu = $Matches['sunucu']
            $portMetni = $Matches['port']
            $sayi = 0

            if (-not [int]::TryParse($portMetni, [ref] $sayi) -or $sayi -lt 1 -or $sayi -gt 65535) {
                throw "Geçersiz port: '$portMetni' ($Hedef). Port 1-65535 arasında bir sayı olmalı."
            }

            $port = $sayi
        }

        [pscustomobject]@{
            Sunucu = $sunucu
            Port   = $port
        }
    }
}
