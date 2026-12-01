# Security hardening: SHA-256 verification for every program setup downloads.
# Expected hashes live in scripts\config\SHA256SUMS ("<sha256>  <file name in the URL>").
# A download that doesn't match, or isn't listed, is deleted and setup stops.
# Set UAIS_ALLOW_UNVERIFIED=1 only to deliberately accept an unlisted file
# (for example after changing a pinned version); a mismatch is never accepted.

$script:ChecksumFile = Join-Path (Split-Path -Parent $PSScriptRoot) "config\SHA256SUMS"

function Get-PinnedSha256 {
    param([string]$Name)
    if (-not (Test-Path $script:ChecksumFile)) { return $null }
    foreach ($line in Get-Content $script:ChecksumFile) {
        if ($line -match '^\s*#' -or -not $line.Trim()) { continue }
        $parts = $line.Trim() -split '\s+', 2
        if ($parts.Count -eq 2 -and $parts[1].Trim() -eq $Name) { return $parts[0].ToLowerInvariant() }
    }
    return $null
}

# Returns $true when the file matches its pinned hash; otherwise deletes it and returns $false.
function Test-DownloadChecksum {
    param([string]$Path, [string]$Url)
    $name = [System.IO.Path]::GetFileName(([Uri]$Url).AbsolutePath)
    $expected = Get-PinnedSha256 -Name $name
    $actual = (Get-FileHash -Path $Path -Algorithm SHA256).Hash.ToLowerInvariant()

    if (-not $expected) {
        if ($env:UAIS_ALLOW_UNVERIFIED -eq "1") {
            Write-Host "   !!  No pinned checksum for $name; accepted because UAIS_ALLOW_UNVERIFIED=1 (sha256 $actual)" -ForegroundColor Yellow
            return $true
        }
        Write-Host "   XX  No pinned checksum for $name in scripts\config\SHA256SUMS. Refusing to install it." -ForegroundColor Red
        Write-Host "       Add its SHA-256 to that file, or rerun with UAIS_ALLOW_UNVERIFIED=1 if you trust it." -ForegroundColor Red
        Remove-Item $Path -Force -ErrorAction SilentlyContinue
        return $false
    }
    if ($actual -ne $expected) {
        Write-Host "   XX  Checksum mismatch for $name. The download may be corrupted or tampered with." -ForegroundColor Red
        Write-Host "       expected $expected" -ForegroundColor Red
        Write-Host "       got      $actual" -ForegroundColor Red
        Remove-Item $Path -Force -ErrorAction SilentlyContinue
        return $false
    }
    Write-Host "   OK  Verified SHA-256 of $name" -ForegroundColor Green
    return $true
}

# For Microsoft installers whose download link always serves the latest build
# (so no fixed hash exists): require a valid Authenticode signature from Microsoft.
function Test-MicrosoftSignature {
    param([string]$Path)
    $sig = Get-AuthenticodeSignature -FilePath $Path
    $isMicrosoft = $sig.SignerCertificate -and $sig.SignerCertificate.Subject -match 'O=Microsoft Corporation'
    if ($sig.Status -eq 'Valid' -and $isMicrosoft) {
        Write-Host "   OK  Verified Microsoft signature of $([System.IO.Path]::GetFileName($Path))" -ForegroundColor Green
        return $true
    }
    Write-Host "   XX  $([System.IO.Path]::GetFileName($Path)) is not validly signed by Microsoft (status: $($sig.Status)). Refusing to run it." -ForegroundColor Red
    Remove-Item $Path -Force -ErrorAction SilentlyContinue
    return $false
}
