@{
    Severity     = @('Error', 'Warning')
    ExcludeRules = @(
        # Etkileşimli menü konsola renkli yazı basmak için Write-Host kullanır.
        'PSAvoidUsingWriteHost'
        # Fonksiyon adları Türkçedir; İngilizce tekil/çoğul denetimi anlamlı değildir.
        'PSUseSingularNouns'
    )
}
