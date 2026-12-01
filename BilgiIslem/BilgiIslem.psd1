@{
    RootModule           = 'BilgiIslem.psm1'
    ModuleVersion        = '1.0.0'
    GUID                 = '6f0b9a51-3c2e-4d8a-9b7e-2a4c1f5e8d13'
    Author               = 'Berat Çağlar'
    Copyright            = '(c) 2026 Berat Çağlar. MIT Lisansı.'
    Description          = 'Hastane Bilgi İşlem birimleri için Windows yönetim araçları: sistem raporu, ağ testi, yazıcı kuyruğu ve geçici dosya temizliği.'
    PowerShellVersion    = '5.1'
    CompatiblePSEditions = @('Desktop', 'Core')
    FunctionsToExport    = @(
        'Get-BISistemRaporu'
        'ConvertTo-BIHtmlRapor'
        'Test-BIAgBaglantisi'
        'Reset-BIYaziciKuyrugu'
        'Clear-BIGeciciDosya'
    )
    CmdletsToExport      = @()
    VariablesToExport    = @()
    AliasesToExport      = @()
    PrivateData          = @{
        PSData = @{
            Tags       = @('Windows', 'IT', 'BilgiIslem', 'Hastane', 'Yonetim', 'Turkce')
            LicenseUri = 'https://github.com/Darkweeber/bilgi-islem-arac-kutusu/blob/main/LICENSE'
            ProjectUri = 'https://github.com/Darkweeber/bilgi-islem-arac-kutusu'
        }
    }
}
