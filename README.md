# KVMem 弹性预填充 / Windows HIP 增量补丁（2026-12-19）

给**已经打过 rk4v4 补丁**的 KVMem 用的**增量**预填充补丁。它只包含相对 rk4v4 基线的干净增量，
不含 rk4v4 本身的改动，也不含 rk4v4 之前未提交的历史改动。

- 生成时间：2026-12-19
- 上游：`kvmem/kvmem`（Apache-2.0）、`simplexai-labs/PolyStrata`（MIT）
- 基线：`yanming119/kvmem-rk4v4-patch`（main，commit `8d279a7848534e48b00196dc932288ac8e66ffd2`）

## 前置条件：必须先打 rk4v4 补丁

本补丁的基线是 **rk4v4 补丁打完之后的源码树**，不是 PolyStrata 的原始 HEAD。
请先按 `kvmem-rk4v4-patch` 的说明把 rk4v4 补丁打上（`apply.ps1` 或手动），再打本补丁。

基线 commit：

| 仓库 | HEAD |
|---|---|
| 根仓库 `kvmem/kvmem` | `6b957db7b84027f4ba906eadf4f1c9030c72bd16` |
| 子模块 `backends/polystrata`（`simplexai-labs/PolyStrata`） | `7c055a76967ea96006c82a996472f66daf0cad96` |

## 这个补丁修了什么

### 1. HIP 预填充缓冲进入可借还池（prompt lend / two_scratch）

- `qwen4.hpp`：`scratch_layouts()` 去掉对 `STRATA_USE_HIP` 的屏蔽，让 HIP 后端也走 two_scratch
  布局，预填充缓冲进入可借还池（`STRATA_HIP_PROMPT_LEND=1` 时生效）。
- `engine.cpp`：`lend_prompt()` 去掉 `all_cached()` 早退，专家借出后能够归还；
  启动阶段不再预先占用 prompt 缓冲；`grow_cache` 等归还逻辑修正；
  `start_swaps` 中 `expert_swaps < 0` 时改用默认值，避免 `bad array new length`。

### 2. Windows VMM release-with-addresses + STRATA_VMM_NO_REUSE（防 0xC0000005 崩溃）

- `cuda.h`：`STRATA_VMM_RELEASE_WITH_ADDRESSES` 去掉 Windows 屏蔽，在 Windows 上同样启用。
- `engine.cpp`：`STRATA_VMM_NO_REUSE=1` 时，`vmm_unmap` 里 `cuMemAddressReserve` 的 hint 传 0，
  不再复用旧地址；Windows 上 release 前先 `cudaDeviceSynchronize`，remap 后做读回探针。
- 解决的问题：`amdhip64_7.dll` → `palresource.cpp:1383` 处访问悬垂 `memRef_` 导致的 0xC0000005 崩溃。

### 3. 其余增量（rk4v4 之后、本轮之前的本地改动）

补丁同时夹带了 rk4v4 之后、本轮预填充修复之前的若干本地改动（gemma4 / inkling2 / qwen35 /
kernels / vram_budget 自适应 headroom / gguf_reader token 索引等），它们与预填充修复混在同一份
工作区 diff 里，未拆 hunk。

## 启动环境变量

```bat
set STRATA_VMM_NO_REUSE=1
set STRATA_HIP_PROMPT_LEND=1
set STRATA_VRAM_PHYSICAL=1