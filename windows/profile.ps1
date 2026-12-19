# set emacs mode command line hotkey
# install psreadline first by "Install-Module -Name PSReadLine -AllowClobber -Force"
if (Get-Command Set-PSReadLineOption -ErrorAction SilentlyContinue) {
    try {
        Set-PSReadLineOption -EditMode Emacs -ErrorAction Stop
    } catch {
        Write-Verbose "Set-PSReadLineOption failed: $_"
    }
}

# editor/pager unified with darwin/.zshenv and linux/.bash_env: nvim and
# less everywhere (scoop ships both: neovim + less in windows-setup.ps1).
# LESS omits -e/-E so less never auto-quits at end-of-file.
$env:EDITOR = 'nvim'
$env:PAGER = 'less'
$env:LESS = '-iR'

# pnpm
if (-not $env:PNPM_HOME) {
    $env:PNPM_HOME = "$env:LOCALAPPDATA\pnpm"
}
$env:PNPM_BIN = "$env:PNPM_HOME\bin"
foreach ($pnpmDir in @($env:PNPM_BIN, $env:PNPM_HOME)) {
    if ((Test-Path $pnpmDir) -and (($env:Path -split ';') -notcontains $pnpmDir)) {
        $env:Path = "$pnpmDir;$env:Path"
    }
}

# starship prompt; config at ~\.config\starship.toml, linked by
# windows-setup.ps1. Without starship, PowerShell keeps its default prompt.
if (Get-Module -ListAvailable -Name posh-git) {
    Import-Module posh-git
}
if (Get-Command starship -ErrorAction SilentlyContinue) {
    Invoke-Expression (&starship init powershell)
}

function enProxy {
    [Environment]::SetEnvironmentVariable("http_proxy", "http://127.0.0.1:8889", "User")
    [Environment]::SetEnvironmentVariable("https_proxy", "http://127.0.0.1:8889", "User")
}

function deProxy {
    [Environment]::SetEnvironmentVariable("http_proxy", $null, "User")
    [Environment]::SetEnvironmentVariable("https_proxy", $null, "User")
}
