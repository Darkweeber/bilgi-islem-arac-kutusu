function Get-BISistemRaporu {
    <#
    .SYNOPSIS
        Bir bilgisayarın donanım, işletim sistemi, disk ve ağ bilgilerini toplar.

    .DESCRIPTION
        Bilgiler CIM (WMI) üzerinden okunur. Uzak bilgisayarlar için hedefte WinRM'in açık
        olması ve çalıştıran kullanıcının yetkili olması gerekir.

    .PARAMETER ComputerName
        Rapor alınacak bilgisayar(lar). Varsayılan: yerel bilgisayar.

    .EXAMPLE
        Get-BISistemRaporu

    .EXAMPLE
        'PC-ACIL-01', 'PC-POLIKLINIK-07' | Get-BISistemRaporu | Select-Object BilgisayarAdi, SeriNo, BellekToplam

    .EXAMPLE
        Get-BISistemRaporu | ConvertTo-BIHtmlRapor | Set-Content -Path .\rapor.html -Encoding UTF8
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(ValueFromPipeline, ValueFromPipelineByPropertyName)]
        [Alias('CN', 'Bilgisayar')]
        [ValidateNotNullOrEmpty()]
        [string[]] $ComputerName = $env:COMPUTERNAME
    )

    process {
        foreach ($bilgisayar in $ComputerName) {
            $cim = @{ ErrorAction = 'Stop' }
            $yerel = @($env:COMPUTERNAME, 'localhost', '.', '127.0.0.1')
            if ($yerel -notcontains $bilgisayar) {
                $cim['ComputerName'] = $bilgisayar
                $cim['OperationTimeoutSec'] = 15
            }

            try {
                $os = Get-CimInstance -ClassName Win32_OperatingSystem @cim
                $cs = Get-CimInstance -ClassName Win32_ComputerSystem @cim
                $bios = Get-CimInstance -ClassName Win32_BIOS @cim
                $islemciler = @(Get-CimInstance -ClassName Win32_Processor @cim)
                $diskler = @(Get-CimInstance -ClassName Win32_LogicalDisk -Filter 'DriveType = 3' @cim)
                $aglar = @(Get-CimInstance -ClassName Win32_NetworkAdapterConfiguration -Filter 'IPEnabled = True' @cim)
            }
            catch {
                Write-Error -Message ("{0} bilgisayarından bilgi alınamadı: {1}" -f $bilgisayar, $_.Exception.Message) -TargetObject $bilgisayar
                continue
            }

            $calisma = (Get-Date) - $os.LastBootUpTime
            $calismaMetni = '{0} gün {1} saat {2} dk' -f $calisma.Days, $calisma.Hours, $calisma.Minutes

            $islemciAdi = ''
            if ($islemciler.Count -gt 0) {
                $islemciAdi = ([string] $islemciler[0].Name).Trim()
            }
            $cekirdek = ($islemciler | Measure-Object -Property NumberOfCores -Sum).Sum
            $mantiksal = ($islemciler | Measure-Object -Property NumberOfLogicalProcessors -Sum).Sum

            $diskBilgileri = foreach ($disk in $diskler) {
                $boyut = [long] $disk.Size
                $bos = [long] $disk.FreeSpace
                $doluluk = 0
                if ($boyut -gt 0) {
                    $doluluk = [math]::Round((($boyut - $bos) / $boyut) * 100, 1)
                }

                [pscustomobject]@{
                    Surucu       = $disk.DeviceID
                    Etiket       = $disk.VolumeName
                    Boyut        = Format-BIBoyut -Bayt $boyut
                    Bos          = Format-BIBoyut -Bayt $bos
                    DolulukYuzde = $doluluk
                    Uyari        = ($doluluk -ge 90)
                }
            }

            $ipAdresleri = @(
                $aglar |
                    ForEach-Object { $_.IPAddress } |
                    Where-Object { $_ -match '^\d{1,3}(\.\d{1,3}){3}$' }
            )
            $macAdresleri = @(
                $aglar |
                    ForEach-Object { $_.MACAddress } |
                    Where-Object { $_ }
            )

            [pscustomobject]@{
                PSTypeName     = 'BilgiIslem.SistemRaporu'
                BilgisayarAdi  = $cs.Name
                Alan           = $cs.Domain
                KullaniciAdi   = $cs.UserName
                Uretici        = $cs.Manufacturer
                Model          = $cs.Model
                SeriNo         = $bios.SerialNumber
                IsletimSistemi = $os.Caption
                Surum          = $os.Version
                Mimari         = $os.OSArchitecture
                SonAcilis      = $os.LastBootUpTime
                CalismaSuresi  = $calismaMetni
                Islemci        = $islemciAdi
                CekirdekSayisi = '{0} çekirdek / {1} mantıksal' -f $cekirdek, $mantiksal
                BellekToplam   = Format-BIBoyut -Bayt ([long] $cs.TotalPhysicalMemory)
                BellekBos      = Format-BIBoyut -Bayt ([long] $os.FreePhysicalMemory * 1024)
                IPAdresleri    = $ipAdresleri
                MACAdresleri   = $macAdresleri
                Diskler        = @($diskBilgileri)
                RaporTarihi    = Get-Date
            }
        }
    }
}
