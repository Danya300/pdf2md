# PDF -> Markdown (layout-aware, DocLayoutNet/NCNN)
# Usage:
#   .\convert.ps1 input.pdf
#   .\convert.ps1 input.pdf out.md
#   .\convert.ps1 input.pdf out.md -AssetDpi 300 -DetectDpi 96
param(
    [Parameter(Mandatory = $true, Position = 0)][string]$InputPdf,
    [Parameter(Position = 1)][string]$OutputMd,
    [string]$AssetDir,
    [int]$DetectDpi = 0,
    [int]$AssetDpi = 0,
    [int]$Page = 0,
    [switch]$ExportPageImage
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$bin = Join-Path $root 'pdf2md.exe'
$model = Join-Path $root 'yolo26n-doclaynet_ncnn_model'

if (-not (Test-Path -LiteralPath $bin)) { throw "pdf2md.exe not found next to this script: $bin" }
if (-not (Test-Path -LiteralPath $model)) { throw "Model directory not found: $model" }

$pdf = (Resolve-Path -LiteralPath $InputPdf).Path

if (-not $OutputMd) {
    $OutputMd = [System.IO.Path]::ChangeExtension($pdf, '.md')
} else {
    $OutputMd = [System.IO.Path]::GetFullPath($OutputMd)
}

if (-not $AssetDir) {
    $AssetDir = Join-Path ([System.IO.Path]::GetDirectoryName($OutputMd)) 'assets'
}

$args_ = @($pdf, $OutputMd, '--asset-dir', $AssetDir, '--model-dir', $model)
if ($DetectDpi -gt 0) { $args_ += @('--detect-dpi', "$DetectDpi") }
if ($AssetDpi -gt 0) { $args_ += @('--asset-dpi', "$AssetDpi") }
if ($Page -gt 0) { $args_ += @('--page', "$Page") }
if ($ExportPageImage) { $args_ += '--export-page-image' }

& $bin @args_
$code = $LASTEXITCODE
if ($code -ne 0) { throw "pdf2md failed with exit code $code" }

Write-Host ""
Write-Host "Markdown: $OutputMd"
Write-Host "Assets:   $AssetDir"
