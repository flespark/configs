$ErrorActionPreference = 'Stop'

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path

function Test-Ps1Syntax {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path
    )

    $tokens = $null
    $parseErrors = $null
    [void][System.Management.Automation.Language.Parser]::ParseFile($Path, [ref]$tokens, [ref]$parseErrors)
    if ($parseErrors -and $parseErrors.Count -gt 0) {
        foreach ($parseError in $parseErrors) {
            $line = $parseError.Extent.StartLineNumber
            Write-Host "PARSE ERROR ${Path}:${line}: $($parseError.Message)"
        }
        throw "Syntax check failed for $Path"
    }
    Write-Host "OK: syntax $Path"
}

$SyntaxFiles = @(
    (Join-Path $RepoRoot 'windows\windows-setup.ps1')
    (Join-Path $RepoRoot 'windows\profile.ps1')
    (Join-Path $RepoRoot 'tests\verify-windows.ps1')
)
foreach ($file in $SyntaxFiles) {
    Test-Ps1Syntax -Path $file
}

$tmpRoot = Join-Path ([System.IO.Path]::GetTempPath()) ('configs-ci-' + [System.Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $tmpRoot -Force | Out-Null

try {
    $tmpHome = Join-Path $tmpRoot 'home'
    $tmpLocalAppData = Join-Path $tmpRoot 'localappdata'
    $tmpProfile = Join-Path $tmpRoot 'profile\Microsoft.PowerShell_profile.ps1'

    New-Item -ItemType Directory -Path $tmpHome -Force | Out-Null
    New-Item -ItemType Directory -Path $tmpLocalAppData -Force | Out-Null

    $setupScript = Join-Path $RepoRoot 'windows\windows-setup.ps1'
    $setupParams = @{
        SkipPackages = $true
        SkipWsl = $true
        SkipPlugins = $true
        HomeDir = $tmpHome
        LocalAppDataDir = $tmpLocalAppData
        ProfilePath = $tmpProfile
    }

    & $setupScript @setupParams
    Write-Host 'OK: windows-setup.ps1 first run'
    & $setupScript @setupParams
    Write-Host 'OK: windows-setup.ps1 second run (idempotency)'

    $expectedFiles = @(
        (Join-Path $tmpHome '.gitconfig')
        (Join-Path $tmpHome '.vimrc')
        (Join-Path $tmpHome '.vim')
        (Join-Path $tmpHome '.editorconfig')
        (Join-Path $tmpHome '.config\ghostty\config')
        (Join-Path $tmpHome '.config\starship.toml')
        (Join-Path $tmpLocalAppData 'nvim\init.vim')
        $tmpProfile
    )
    foreach ($path in $expectedFiles) {
        if (!(Test-Path -Path $path)) {
            throw "Missing expected file: $path"
        }
        Write-Host "OK: exists $path"
    }

    $profileLiteral = $tmpProfile.Replace("'", "''")
    $localAppDataLiteral = $tmpLocalAppData.Replace("'", "''")
    $childTemplate = @'
$env:LOCALAPPDATA = '__LOCALAPPDATA__'; $env:EDITOR = ''; $env:PAGER = ''; $env:LESS = ''; $env:PNPM_HOME = ''; . '__PROFILE__'; if ($env:EDITOR -ne 'nvim') { throw ('EDITOR expected nvim, got ' + $env:EDITOR) }; if ($env:PAGER -ne 'less') { throw ('PAGER expected less, got ' + $env:PAGER) }; if ($env:LESS -ne '-iR') { throw ('LESS expected -iR, got ' + $env:LESS) }; if (-not [bool]$env:PNPM_HOME) { throw 'PNPM_HOME is empty' }; Write-Host ('profile env: EDITOR=' + $env:EDITOR + ' PAGER=' + $env:PAGER + ' LESS=' + $env:LESS + ' PNPM_HOME=' + $env:PNPM_HOME)
'@
    $childScript = $childTemplate.Replace('__LOCALAPPDATA__', $localAppDataLiteral).Replace('__PROFILE__', $profileLiteral)

    & pwsh -NoProfile -Command $childScript
    if ($LASTEXITCODE -ne 0) {
        throw "Profile environment verification failed with exit code $LASTEXITCODE"
    }
    Write-Host 'OK: profile environment verified'
}
finally {
    Remove-Item -Recurse -Force $tmpRoot
}

Write-Host 'OK: windows verification passed'
