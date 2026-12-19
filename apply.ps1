<#
.SYNOPSIS
  在已打 rk4v4 补丁的 KVMem 源码树上打本增量预填充补丁。
.DESCRIPTION
  对 patches\prefill-polystrata.patch 里的 4 个文件逐个 git apply，每个目标文件先备份 .bak。
  -SourceRoot 指向 KVMem 源码根目录（其下 backends\polystrata 是子模块工作树）。
.EXAMPLE
  .\apply.ps1 -SourceRoot H:\work\train\kvllama\kvmem-poly2
#>
param(
  [string]$SourceRoot = 'H:\work\train\kvllama\kvmem-poly2',
  [switch]$CheckOnly
)
$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent $MyInvocation.MyCommand.Definition
$patch = Join-Path $repoRoot 'patches\prefill-polystrata.patch'
$poly = Join-Path $SourceRoot 'backends\polystrata'

if (-not (Test-Path -LiteralPath $patch)) { throw "patch not found: $patch" }
if (-not (Test-Path -LiteralPath $poly)) { throw "backends\polystrata not found under: $SourceRoot" }

$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$files = @(
  'engine/src/poly/qwen4.hpp',
  'engine/src/poly/engine.cpp',
  'engine/include/strata/hip_compat/cuda.h',
  'engine/include/strata/hip_compat/cuda_runtime.h'
)

Set-Location -LiteralPath $poly

if ($CheckOnly) {
  Write-Output "=== check only ==="
  git apply --check --verbose $patch
  Write-Output ("check_rc=" + $LASTEXITCODE)
  return
}

foreach ($f in $files) {
  $t = Join-Path $poly ($f -replace '/', '\')
  if (Test-Path -LiteralPath $t) {
    Copy-Item -LiteralPath $t -Destination ($t + ".bak-prefill-$stamp") -Force
  }
}

Write-Output "=== applying patch ==="
git apply --verbose $patch
$rc = $LASTEXITCODE
Write-Output ("apply_rc=" + $rc)
if ($rc -ne 0) {
  Write-Output "patch failed; .bak-prefill-$stamp backups kept. Restore manually if needed."
  exit $rc
}
Write-Output "done. Rebuild strata-poly, stop the service, then deploy."