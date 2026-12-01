function Test-BIYonetici {
    <#
    .SYNOPSIS
        Geçerli oturumun yönetici yetkisiyle çalışıp çalışmadığını döndürür.
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    param()

    $kimlik = [System.Security.Principal.WindowsIdentity]::GetCurrent()
    $asil = New-Object -TypeName System.Security.Principal.WindowsPrincipal -ArgumentList $kimlik
    $asil.IsInRole([System.Security.Principal.WindowsBuiltInRole]::Administrator)
}
