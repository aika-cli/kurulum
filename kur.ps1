# AIKA kapalı beta kurulumu (Windows). Davet kodunu sorar, son sürümü indirir, SHA-256
# özetini denetler, `aika kur` ile kurar ve kodu `aika login` ile kaydeder.
# Kullanım: irm https://raw.githubusercontent.com/aika-cli/kurulum/main/kur.ps1 | iex
& {
    $ErrorActionPreference = 'Stop'
    # The code is piped into `aika login`: without a byte order mark before it.
    $OutputEncoding = New-Object System.Text.UTF8Encoding $false
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $repo = 'aika-cli/aika'
    $asset = 'aika-windows-x86_64.exe'

    if (-not [Environment]::Is64BitOperatingSystem) {
        Write-Host 'AIKA 64 bit Windows ister; bu bilgisayar 32 bit.'
        return
    }
    Write-Host ''
    Write-Host 'AIKA kapalı beta kurulumu'
    $secure = Read-Host 'Davet kodunu yapıştırıp Enter''a basın (ekranda görünmez)' -AsSecureString
    $pointer = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
    try {
        $code = ([Runtime.InteropServices.Marshal]::PtrToStringBSTR($pointer)).Trim()
    } finally {
        [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($pointer)
    }
    if (-not $code) {
        Write-Host 'Davet kodu girilmedi; hiçbir şey yapılmadı.'
        return
    }

    $api = @{ Authorization = "Bearer $code"; 'User-Agent' = 'aika-kurulum'; Accept = 'application/vnd.github+json' }
    try {
        $release = Invoke-RestMethod -Uri "https://api.github.com/repos/$repo/releases/latest" -Headers $api -UseBasicParsing
    } catch {
        $status = 0
        if ($_.Exception.Response) { $status = [int]$_.Exception.Response.StatusCode }
        if ($status -eq 401) {
            Write-Host 'Davet kodu kabul edilmedi: yanlış kopyalanmış ya da süresi dolmuş olabilir. Kodu veren kişiden yenisini isteyin.'
        } elseif ($status -eq 403 -or $status -eq 404) {
            Write-Host 'Bu davet koduyla AIKA görülemiyor. Kodu veren kişiden yenisini isteyin.'
        } else {
            Write-Host "GitHub'a ulaşılamadı; internet bağlantısını kontrol edip yeniden deneyin. ($($_.Exception.Message))"
        }
        return
    }
    $program = $release.assets | Where-Object { $_.name -eq $asset }
    $digest = $release.assets | Where-Object { $_.name -eq "$asset.sha256" }
    if (-not $program -or -not $digest) {
        Write-Host "Son sürümde ($($release.name)) Windows programı yok."
        return
    }

    $folder = Join-Path ([IO.Path]::GetTempPath()) ('aika-kurulum-' + [Guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $folder | Out-Null
    try {
        $file = Join-Path $folder $asset
        $get = @{ Authorization = "Bearer $code"; 'User-Agent' = 'aika-kurulum'; Accept = 'application/octet-stream' }
        Write-Host "$($release.name) indiriliyor…"
        # Windows PowerShell's progress bar makes large downloads very slow.
        $ProgressPreference = 'SilentlyContinue'
        Invoke-WebRequest -Uri $program.url -Headers $get -OutFile $file -UseBasicParsing
        Invoke-WebRequest -Uri $digest.url -Headers $get -OutFile "$file.sha256" -UseBasicParsing
        $expected = ((Get-Content "$file.sha256" -Raw).Trim() -split '\s+')[0].ToLower()
        $actual = (Get-FileHash $file -Algorithm SHA256).Hash.ToLower()
        if ($expected -ne $actual) {
            Write-Host 'İndirilen program özetiyle tutmuyor; kurulmadı. Yeniden deneyin.'
            return
        }
        & $file kur
        if ($LASTEXITCODE -ne 0) {
            Write-Host 'Kurulum tamamlanmadı; yukarıdaki iletiye bakın.'
            return
        }
        $code | & $file login
        if ($LASTEXITCODE -ne 0) {
            Write-Host 'AIKA kuruldu ama davet kodu kaydedilemedi; yeni bir terminalde aika giriş yazıp kodu yeniden girin.'
            return
        }
        Write-Host ''
        Write-Host 'Hazır. Yeni bir terminal açın, projenizin klasörüne gidin ve aika yazın.'
    } finally {
        $code = $null
        Remove-Item -Recurse -Force $folder -ErrorAction SilentlyContinue
    }
}
