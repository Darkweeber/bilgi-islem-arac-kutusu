function Format-BIBoyut {
    <#
    .SYNOPSIS
        Bayt cinsinden bir boyutu okunabilir hale getirir (ör. 1536 -> "1,5 KB").
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory, ValueFromPipeline)]
        [ValidateScript({ $_ -ge 0 })]
        [long] $Bayt
    )

    process {
        $birimler = @('B', 'KB', 'MB', 'GB', 'TB', 'PB')
        $deger = [double] $Bayt
        $sira = 0

        while ($deger -ge 1024 -and $sira -lt ($birimler.Count - 1)) {
            $deger = $deger / 1024
            $sira++
        }

        $kultur = [System.Globalization.CultureInfo]::GetCultureInfo('tr-TR')
        '{0} {1}' -f $deger.ToString('0.#', $kultur), $birimler[$sira]
    }
}
