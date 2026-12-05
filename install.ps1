#requires -Version 5.1
<#
.SYNOPSIS
    Установка pdf2md для Windows x64: бинарник + модель из GitHub Release + Streamlit UI.

.DESCRIPTION
    Скачивает bundle из релиза, распаковывает в -InstallDir, создаёт venv и ставит
    streamlit. Каталог установки должен быть без кириллицы: NCNN не умеет открывать
    файлы модели по путям с не-ASCII символами.

.PARAMETER InstallDir
    Куда ставить. По умолчанию %LOCALAPPDATA%\pdf2md.

.PARAMETER Tag
    Тег релиза. По умолчанию берётся последний релиз.

.PARAMETER Force
    Переустановить поверх существующей установки.

.PARAMETER SkipUi
    Не ставить веб-интерфейс (только CLI).

.EXAMPLE
    .\install.ps1
.EXAMPLE
    .\install.ps1 -InstallDir C:\tools\pdf2md -Force
#>
[CmdletBinding()]
param(
    [string]$InstallDir = (Join-Path $env:LOCALAPPDATA 'pdf2md'),
    [string]$Tag,
    [switch]$Force,
    [switch]$SkipUi
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$repo = 'Danya300/pdf2md'
$bundleName = 'pdf2md-win-x64.zip'

function Write-Step($text) { Write-Host "==> $text" -ForegroundColor Cyan }
function Write-Warn($text) { Write-Host "!!  $text" -ForegroundColor Yellow }

# --- проверки окружения -----------------------------------------------------

if ($env:PROCESSOR_ARCHITECTURE -ne 'AMD64') {
    throw "Поддерживается только Windows x64 (PROCESSOR_ARCHITECTURE=$env:PROCESSOR_ARCHITECTURE)."
}

$InstallDir = [IO.Path]::GetFullPath($InstallDir)

if ($InstallDir -match '[^\u0000-\u007F]') {
    Write-Warn "Путь установки содержит не-ASCII символы: $InstallDir"
    Write-Warn "Модель NCNN по такому пути не загрузится. Укажите -InstallDir с ASCII-путём,"
    Write-Warn "например: -InstallDir C:\tools\pdf2md"
    throw 'Каталог установки должен быть без кириллицы.'
}

$python = (Get-Command python -ErrorAction SilentlyContinue)
if (-not $SkipUi -and -not $python) {
    Write-Warn 'python не найден в PATH — веб-интерфейс не будет установлен. Используйте -SkipUi, чтобы убрать это предупреждение.'
    $SkipUi = $true
}

# --- релиз ------------------------------------------------------------------

$apiLatest = "https://api.github.com/repos/$repo/releases/latest"
if ($Tag) {
    $apiUrl = "https://api.github.com/repos/$repo/releases/tags/$Tag"
} else {
    $apiUrl = $apiLatest
}

Write-Step "Получаю информацию о релизе ($apiUrl)"
$release = Invoke-RestMethod -Uri $apiUrl -Headers @{ 'User-Agent' = 'pdf2md-installer' }
Write-Step "Релиз: $($release.tag_name)"

$asset = $release.assets | Where-Object { $_.name -eq $bundleName } | Select-Object -First 1
if (-not $asset) {
    throw "В релизе $($release.tag_name) нет ассета $bundleName."
}

$tmp = Join-Path ([IO.Path]::GetTempPath()) ("pdf2md-" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $tmp | Out-Null

try {
    $zip = Join-Path $tmp $bundleName
    Write-Step "Скачиваю $($asset.name) ($([math]::Round($asset.size / 1MB, 1)) МБ)"
    Invoke-WebRequest -Uri $asset.browser_download_url -OutFile $zip -UseBasicParsing

    $sumsAsset = $release.assets | Where-Object { $_.name -eq 'SHA256SUMS.txt' } | Select-Object -First 1
    if ($sumsAsset) {
        $sumsFile = Join-Path $tmp 'SHA256SUMS.txt'
        Invoke-WebRequest -Uri $sumsAsset.browser_download_url -OutFile $sumsFile -UseBasicParsing
        $line = Get-Content $sumsFile | Where-Object { $_ -match [regex]::Escape($bundleName) } | Select-Object -First 1
        if ($line) {
            $expected = ($line -split '\s+')[0]
            $actual = (Get-FileHash -Path $zip -Algorithm SHA256).Hash.ToLower()
            if ($expected.ToLower() -ne $actual) {
                throw "SHA256 не совпал: ожидался $expected, получен $actual"
            }
            Write-Step 'SHA256 совпал'
        }
    }

    if ((Test-Path $InstallDir) -and -not $Force) {
        $existing = Get-ChildItem $InstallDir -Force -ErrorAction SilentlyContinue
        if ($existing) {
            throw "Каталог $InstallDir не пуст. Используйте -Force для переустановки."
        }
    }

    Write-Step "Распаковываю в $InstallDir"
    New-Item -ItemType Directory -Force -Path $InstallDir | Out-Null
    Expand-Archive -Path $zip -DestinationPath $InstallDir -Force
}
finally {
    Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue
}

# --- скрипты из репозитория -------------------------------------------------

$repoRoot = $PSScriptRoot
foreach ($name in @('convert.ps1', 'pdf2md-convert.cmd', 'start-ui.cmd', 'app.py')) {
    $src = Join-Path $repoRoot $name
    $dst = Join-Path $InstallDir $name
    if (-not (Test-Path $src)) { continue }
    # установка прямо в распакованный репозиторий: копировать файл самого в себя не нужно
    if ([IO.Path]::GetFullPath($src) -eq [IO.Path]::GetFullPath($dst)) { continue }
    Copy-Item $src $dst -Force
}

# --- веб-интерфейс ----------------------------------------------------------

if (-not $SkipUi) {
    $venv = Join-Path $InstallDir '.venv'
    if (-not (Test-Path $venv)) {
        Write-Step 'Создаю venv'
        & python -m venv $venv
        if ($LASTEXITCODE -ne 0) { throw 'Не удалось создать venv.' }
    }
    $py = Join-Path $venv 'Scripts\python.exe'
    Write-Step 'Ставлю streamlit'
    & $py -m pip install --quiet --upgrade pip
    & $py -m pip install --quiet streamlit
    if ($LASTEXITCODE -ne 0) { throw 'Не удалось установить streamlit.' }
}

# --- итог -------------------------------------------------------------------

Write-Host ''
Write-Step 'Готово'
Write-Host "Каталог установки: $InstallDir"
Write-Host ''
Write-Host 'CLI:'
Write-Host "  $InstallDir\convert.ps1 `"C:\path\input.pdf`""
Write-Host ''
if (-not $SkipUi) {
    Write-Host 'Веб-интерфейс:'
    Write-Host "  $InstallDir\start-ui.cmd"
    Write-Host '  затем откройте http://127.0.0.1:8501'
}
