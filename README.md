# KVMem 弹性预填充 / Windows HIP 增量补丁（4 文件）

给**已经打过 rk4v4 补丁**的 KVMem 用的**增量**补丁。本仓库只含 4 个文件的干净增量，
不含 rk4v4 本身的改动，也不含 rk4v4 之前未提交的历史改动。

- 生成时间：2026-12-19（2026-12-20 修订：前两项修复默认开启）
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

## 补丁内容（恰好 4 个文件）

| 文件 | 改动 |
|---|---|
| `engine/src/poly/qwen4.hpp` | `scratch_layouts()` 去掉对 `STRATA_USE_HIP` 的屏蔽，让 HIP 后端也走 two_scratch 布局，预填充缓冲进入可借还池。 |
| `engine/src/poly/engine.cpp` | `hip_prompt_lend_enabled()` 默认开启（未设/空串→true，仅显式 `STRATA_HIP_PROMPT_LEND=0` 关闭）；`vmm_no_reuse_enabled()` 默认开启（未设/空串→true，仅显式 `STRATA_VMM_NO_REUSE=0` 关闭）；`lend_prompt()` 去掉 `all_cached()` 早退，专家借出后能归还；启动阶段不再预先占用 prompt 缓冲；`grow_cache` 归还闸门修正（arena 低于 `exp_at_+kTail` 时补映射再判定）；`start_swaps` 中 `expert_swaps < 0` 改用默认值；`STRATA_VMM_NO_REUSE` 开关（`cuMemAddressReserve` hint 传 0）与释放地址修复；Windows 上 release 前 `cudaDeviceSynchronize`、remap 后读回探针；`trim_stage`/staging 默认在 Windows 上保持原行为；`lend_trace` 诊断。 |
| `engine/include/strata/hip_compat/cuda.h` | Windows 上启用 `STRATA_VMM_RELEASE_WITH_ADDRESSES`（配合 `STRATA_VMM_NO_REUSE` 使用）。 |
| `engine/include/strata/hip_compat/cuda_runtime.h` | 补 `cudaDevAttrUnifiedAddressing` / `cudaDevAttrCanUseHostPointerForRegisteredMem` 两个宏映射。 |

统计：4 文件，+160 / -29 行。

## 启动与环境变量（前两项默认开启）

默认版**无需设置任何环境变量**，打完补丁直接启动即可：

```bat
START-HERE-CN.bat
