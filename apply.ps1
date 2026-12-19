<#
.SYNOPSIS
  在已打 rk4v4 补丁的 KVMem 源码树上打本增量预填充补丁。
.DESCRIPTION
  对 patches\prefill-polystrata.patch 里的 28 个文件逐个 git apply，每个目标文件先备份 .bak。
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
  'engine/CMakeLists.txt',
  'engine/cmake/strata_poly.cmake',
  'engine/include/strata/artifact/gguf_reader.hpp',
  'engine/include/strata/hip_compat/cuda.h',
  'engine/include/strata/hip_compat/cuda_runtime.h',
  'engine/include/strata/poly/kernels.hpp',
  'engine/include/strata/poly/vram_budget.hpp',
  'engine/src/kernels/cuda/dense_i8_tc.cu',
  'engine/src/kernels/cuda/iq_kernels.cu',
  'engine/src/poly/cpu_experts.cpp',
  'engine/src/poly/cpu_iq_avx2_8row.inc',
  'engine/src/poly/dense_tc.cu',
  'engine/src/poly/engine.cpp',
  'engine/src/poly/engine.hpp',
  'engine/src/poly/gemma4.cpp',
  'engine/src/poly/gemma4.hpp',
  'engine/src/poly/inkling2.cpp',
  'engine/src/poly/inkling2.cu',
  'engine/src/poly/inkling2.hpp',
  'engine/src/poly/inkling2_kernels.hpp',
  'engine/src/poly/inkling2_pictures.cpp',
  'engine/src/poly/kernels.cu',
  'engine/src/poly/mmq_own.cu',
  'engine/src/poly/prefill_q8_gemm.cu',
  'engine/src/poly/qwen35.cpp',
  'engine/src/poly/qwen35.hpp',
  'engine/src/poly/qwen4.hpp',
  'engine/src/poly/vram_budget_test.cpp'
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