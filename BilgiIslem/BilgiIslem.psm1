#Requires -Version 5.1
Set-StrictMode -Version Latest

# Önce yardımcı (dışa aktarılmayan) fonksiyonlar, sonra genel fonksiyonlar yüklenir.
$ozel  = @(Get-ChildItem -Path (Join-Path $PSScriptRoot 'Private') -Filter '*.ps1' -ErrorAction SilentlyContinue)
$genel = @(Get-ChildItem -Path (Join-Path $PSScriptRoot 'Public')  -Filter '*.ps1' -ErrorAction SilentlyContinue)

foreach ($dosya in @($ozel + $genel)) {
    . $dosya.FullName
}

Export-ModuleMember -Function $genel.BaseName
