#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.3.0' }

BeforeAll {
    $script:ManifestYolu = Join-Path -Path $PSScriptRoot -ChildPath '..\BilgiIslem\BilgiIslem.psd1'
    Import-Module -Name $script:ManifestYolu -Force
}

AfterAll {
    Remove-Module -Name BilgiIslem -ErrorAction SilentlyContinue
}

Describe 'Modül' {
    It 'manifest geçerlidir' {
        { Test-ModuleManifest -Path $script:ManifestYolu -ErrorAction Stop } | Should -Not -Throw
    }

    It 'beklenen fonksiyonları dışa aktarır' {
        $beklenen = @(
            'Clear-BIGeciciDosya'
            'ConvertTo-BIHtmlRapor'
            'Get-BISistemRaporu'
            'Reset-BIYaziciKuyrugu'
            'Test-BIAgBaglantisi'
        )
        @(Get-Command -Module BilgiIslem | Select-Object -ExpandProperty Name | Sort-Object) | Should -Be $beklenen
    }

    It 'yardımcı fonksiyonları dışa aktarmaz' {
        Get-Command -Module BilgiIslem -Name 'Format-BIBoyut' -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
    }

    It 'her genel fonksiyonun yardım açıklaması vardır' {
        foreach ($komut in Get-Command -Module BilgiIslem) {
            (Get-Help -Name $komut.Name).Synopsis | Should -Not -BeNullOrEmpty -Because $komut.Name
        }
    }
}

Describe 'Format-BIBoyut' {
    It '<Bayt> bayt -> "<Beklenen>"' -TestCases @(
        @{ Bayt = 0; Beklenen = '0 B' }
        @{ Bayt = 1023; Beklenen = '1023 B' }
        @{ Bayt = 1024; Beklenen = '1 KB' }
        @{ Bayt = 1536; Beklenen = '1,5 KB' }
        @{ Bayt = 1073741824; Beklenen = '1 GB' }
        @{ Bayt = 5905580032; Beklenen = '5,5 GB' }
    ) {
        InModuleScope BilgiIslem -Parameters @{ Bayt = $Bayt } {
            param($Bayt)
            Format-BIBoyut -Bayt $Bayt
        } | Should -Be $Beklenen
    }

    It 'negatif değeri reddeder' {
        { InModuleScope BilgiIslem { Format-BIBoyut -Bayt -1 } } | Should -Throw
    }
}

Describe 'ConvertFrom-BIHedef' {
    It 'portsuz hedefi ayırır' {
        $sonuc = InModuleScope BilgiIslem { ConvertFrom-BIHedef -Hedef 'sunucu01' }
        $sonuc.Sunucu | Should -Be 'sunucu01'
        $sonuc.Port | Should -BeNullOrEmpty
    }

    It 'portlu hedefi ayırır' {
        $sonuc = InModuleScope BilgiIslem { ConvertFrom-BIHedef -Hedef ' db.hastane.local:1521 ' }
        $sonuc.Sunucu | Should -Be 'db.hastane.local'
        $sonuc.Port | Should -Be 1521
    }

    It 'IPv6 adresini port olmadan kabul eder' {
        $sonuc = InModuleScope BilgiIslem { ConvertFrom-BIHedef -Hedef 'fe80::1' }
        $sonuc.Sunucu | Should -Be 'fe80::1'
        $sonuc.Port | Should -BeNullOrEmpty
    }

    It '"<Hedef>" için hata verir' -TestCases @(
        @{ Hedef = 'sunucu:abc' }
        @{ Hedef = 'sunucu:0' }
        @{ Hedef = 'sunucu:70000' }
        @{ Hedef = 'sunucu:' }
        @{ Hedef = ':443' }
        @{ Hedef = 'iki kelime' }
    ) {
        { InModuleScope BilgiIslem -Parameters @{ Hedef = $Hedef } { param($Hedef) ConvertFrom-BIHedef -Hedef $Hedef } } | Should -Throw
    }
}

Describe 'Test-BIAgBaglantisi' {
    It 'açık TCP portunu erişilebilir bulur' {
        $dinleyici = New-Object -TypeName System.Net.Sockets.TcpListener -ArgumentList ([System.Net.IPAddress]::Loopback), 0
        $dinleyici.Start()
        try {
            $port = $dinleyici.LocalEndpoint.Port
            $sonuc = Test-BIAgBaglantisi -Hedef "127.0.0.1:$port" -ZamanAsimiMs 3000
            $sonuc.Yontem | Should -Be 'TCP'
            $sonuc.Basarili | Should -BeTrue
            $sonuc.Durum | Should -Be 'Erişilebilir'
            $sonuc.Port | Should -Be $port
        }
        finally {
            $dinleyici.Stop()
        }
    }

    It 'kapalı portu erişilemiyor olarak raporlar' {
        $gecici = New-Object -TypeName System.Net.Sockets.TcpListener -ArgumentList ([System.Net.IPAddress]::Loopback), 0
        $gecici.Start()
        $port = $gecici.LocalEndpoint.Port
        $gecici.Stop()

        $sonuc = Test-BIAgBaglantisi -Hedef "127.0.0.1:$port" -ZamanAsimiMs 3000
        $sonuc.Basarili | Should -BeFalse
        $sonuc.Durum | Should -Be 'Erişilemiyor'
    }

    It 'portsuz hedefi ping ile test eder' {
        $sonuc = Test-BIAgBaglantisi -Hedef '127.0.0.1'
        $sonuc.Yontem | Should -Be 'Ping'
        $sonuc.Basarili | Should -BeTrue
    }

    It 'birden fazla hedefi pipeline ile alır' {
        $sonuc = @('127.0.0.1', 'localhost') | Test-BIAgBaglantisi
        $sonuc.Count | Should -Be 2
    }

    It 'yapılandırma dosyasındaki adları kullanır' {
        $yol = Join-Path -Path $TestDrive -ChildPath 'hedefler.json'
        $icerik = '{ "hedefler": [ { "ad": "Yerel makine", "hedef": "127.0.0.1" }, { "hedef": "localhost" } ] }'
        Set-Content -LiteralPath $yol -Value $icerik -Encoding UTF8

        $sonuc = @(Test-BIAgBaglantisi -YapilandirmaDosyasi $yol)
        $sonuc.Count | Should -Be 2
        $sonuc[0].Ad | Should -Be 'Yerel makine'
        $sonuc[1].Ad | Should -Be 'localhost'
    }

    It 'geçersiz hedefte hata yazar ve diğerlerine devam eder' {
        $sonuc = @(Test-BIAgBaglantisi -Hedef 'sunucu:abc', '127.0.0.1' -ErrorAction SilentlyContinue -ErrorVariable hatalar)
        $sonuc.Count | Should -Be 1
        $hatalar.Count | Should -BeGreaterThan 0
    }
}

Describe 'Clear-BIGeciciDosya' {
    BeforeEach {
        $klasor = Join-Path -Path $TestDrive -ChildPath ([guid]::NewGuid().ToString())
        $altKlasor = Join-Path -Path $klasor -ChildPath 'alt'
        New-Item -ItemType Directory -Path $altKlasor -Force | Out-Null

        $eski = Join-Path -Path $klasor -ChildPath 'eski.tmp'
        $eskiAlt = Join-Path -Path $altKlasor -ChildPath 'eski.log'
        $yeni = Join-Path -Path $klasor -ChildPath 'yeni.tmp'

        Set-Content -LiteralPath $eski -Value ('x' * 100)
        Set-Content -LiteralPath $eskiAlt -Value ('y' * 50)
        Set-Content -LiteralPath $yeni -Value 'z'

        (Get-Item -LiteralPath $eski).LastWriteTime = (Get-Date).AddDays(-30)
        (Get-Item -LiteralPath $eskiAlt).LastWriteTime = (Get-Date).AddDays(-30)
    }

    It '-WhatIf ile hiçbir dosyayı silmez' {
        Clear-BIGeciciDosya -Yol $klasor -GunSayisi 7 -WhatIf | Out-Null
        $eski | Should -Exist
        $eskiAlt | Should -Exist
        $yeni | Should -Exist
    }

    It 'yalnızca eski dosyaları siler (alt klasörler dahil)' {
        $sonuc = Clear-BIGeciciDosya -Yol $klasor -GunSayisi 7 -Confirm:$false
        $eski | Should -Not -Exist
        $eskiAlt | Should -Not -Exist
        $yeni | Should -Exist
        $sonuc.SilinenDosya | Should -Be 2
        $sonuc.AtlananDosya | Should -Be 0
        $sonuc.KazanilanBayt | Should -BeGreaterThan 0
    }

    It 'olmayan klasörü sorunsuz atlar' {
        $sonuc = Clear-BIGeciciDosya -Yol (Join-Path -Path $TestDrive -ChildPath 'olmayan') -Confirm:$false
        $sonuc.SilinenDosya | Should -Be 0
    }
}

Describe 'Reset-BIYaziciKuyrugu' {
    BeforeEach {
        Mock -ModuleName BilgiIslem Stop-Service { }
        Mock -ModuleName BilgiIslem Start-Service { }
        Mock -ModuleName BilgiIslem Get-ChildItem { @() }
        Mock -ModuleName BilgiIslem Get-Service { [pscustomobject]@{ Status = 'Running' } }
    }

    It 'yönetici değilse hata verir ve servise dokunmaz' {
        Mock -ModuleName BilgiIslem Test-BIYonetici { $false }
        { Reset-BIYaziciKuyrugu -Confirm:$false } | Should -Throw '*yönetici*'
        Should -Invoke -ModuleName BilgiIslem -CommandName Stop-Service -Times 0 -Exactly
    }

    It 'servisi durdurup yeniden başlatır' {
        Mock -ModuleName BilgiIslem Test-BIYonetici { $true }
        $sonuc = Reset-BIYaziciKuyrugu -Confirm:$false
        Should -Invoke -ModuleName BilgiIslem -CommandName Stop-Service -Times 1 -Exactly
        Should -Invoke -ModuleName BilgiIslem -CommandName Start-Service -Times 1 -Exactly
        $sonuc.SilinenDosya | Should -Be 0
        $sonuc.ServisDurumu | Should -Be 'Running'
    }

    It '-WhatIf ile servise dokunmaz' {
        Mock -ModuleName BilgiIslem Test-BIYonetici { $true }
        Reset-BIYaziciKuyrugu -WhatIf
        Should -Invoke -ModuleName BilgiIslem -CommandName Stop-Service -Times 0 -Exactly
        Should -Invoke -ModuleName BilgiIslem -CommandName Start-Service -Times 0 -Exactly
    }
}

Describe 'ConvertTo-BIHtmlRapor' {
    BeforeAll {
        $ornek = [pscustomobject]@{
            BilgisayarAdi  = 'PC-<script>'
            IsletimSistemi = 'Windows 11 Pro'
            IPAdresleri    = @('10.0.0.5', '10.0.0.6')
            SonAcilis      = [datetime]::new(2026, 12, 1, 8, 30, 0)
            Diskler        = @(
                [pscustomobject]@{ Surucu = 'C:'; Etiket = 'Sistem'; Boyut = '237,9 GB'; Bos = '12 GB'; DolulukYuzde = 95; Uyari = $true }
                [pscustomobject]@{ Surucu = 'D:'; Etiket = 'Veri'; Boyut = '931,5 GB'; Bos = '500 GB'; DolulukYuzde = 46.3; Uyari = $false }
            )
        }
    }

    It 'geçerli bir HTML belgesi üretir' {
        $html = $ornek | ConvertTo-BIHtmlRapor
        $html | Should -Match '<!DOCTYPE html>'
        $html | Should -Match '<meta charset="utf-8">'
    }

    It 'değerleri HTML olarak kodlar' {
        $html = $ornek | ConvertTo-BIHtmlRapor
        $html | Should -Match 'PC-&lt;script&gt;'
        $html | Should -Not -Match '<script'
    }

    It 'dizileri ve tarihleri okunur yazar' {
        $html = $ornek | ConvertTo-BIHtmlRapor
        $html | Should -Match '10\.0\.0\.5, 10\.0\.0\.6'
        $html | Should -Match '01\.12\.2026 08:30'
    }

    It 'dolu diski vurgular' {
        $html = $ornek | ConvertTo-BIHtmlRapor
        ([regex]::Matches($html, 'class="uyari"')).Count | Should -Be 1
    }

    It 'birden fazla raporu tek sayfada birleştirir' {
        $html = @($ornek, $ornek) | ConvertTo-BIHtmlRapor
        ([regex]::Matches($html, '<section>')).Count | Should -Be 2
        ([regex]::Matches($html, '<!DOCTYPE html>')).Count | Should -Be 1
    }
}

Describe 'Get-BISistemRaporu' {
    BeforeAll {
        $rapor = Get-BISistemRaporu
    }

    It 'yerel bilgisayarın adını döndürür' {
        $rapor.BilgisayarAdi | Should -Be $env:COMPUTERNAME
    }

    It 'en az bir disk raporlar' {
        @($rapor.Diskler).Count | Should -BeGreaterThan 0
        @($rapor.Diskler)[0].Surucu | Should -Match '^[A-Z]:$'
    }

    It 'belleği okunur biçimde verir' {
        $rapor.BellekToplam | Should -Match '^\d+(,\d)? (MB|GB|TB)$'
    }

    It 'işletim sistemi bilgisini içerir' {
        $rapor.IsletimSistemi | Should -Match 'Windows'
    }

    It 'ulaşılamayan bilgisayar için hata yazar' {
        $sonuc = Get-BISistemRaporu -ComputerName 'olmayan-bilgisayar-bi-test' -ErrorAction SilentlyContinue -ErrorVariable hata
        $sonuc | Should -BeNullOrEmpty
        $hata | Should -Not -BeNullOrEmpty
    }
}
