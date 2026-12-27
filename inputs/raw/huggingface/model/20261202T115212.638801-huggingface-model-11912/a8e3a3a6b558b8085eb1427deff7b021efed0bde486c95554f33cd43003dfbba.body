---
license: apache-2.0
base_model: Qwen/Qwen3.8-27B
tags:
- gguf
- quantized
- q4_0
- llama.cpp
---

<img src="https://huggingface.co/fraQtl/Qwen3.8-27B-GGUF/resolve/main/Qwen3.8-27B-GGUF.png" alt="Qwen3.8-27B-GGUF">

# Qwen3.8-27B fraQtl Q4_0

**On MMLU-Pro, the fraQtl Q4_0 changes 23 % fewer of the original model's answers than unsloth Q4_0 (sealed even half: 605 vs 789), at 160 fewer bytes. Tool calling (BFCL v4 live) is level with unsloth Q4_0 within our pre-set 2 % margin.**

## Closeness to the original: MMLU-Pro
All 12,032 questions, thinking off, first-letter answer, every file fetched by sha256 and scored in the same run. The even-id half (6,020) was sealed and opened only after the build passed its quality gate; it decides.

| File | Bytes | Changed vs original (even half) | Changed (all 12,032) | Right answers broken (all) | Right (all) |
|---|---|---|---|---|---|
| Original bf16 (`Qwen/Qwen3.8-27B`) | | — | — | — | 7,590 |
| unsloth Q4_0 | 16,056,478,688 | 789 | 1,555 | 473 | 7,475 |
| **fraQtl Q4_0 (this repo)** | **16,056,478,528** | **605** | **1,213** | **380** | **7,483** |

Paired against unsloth Q4_0 (exact McNemar, two-sided): even half 227 only-ours vs 411 only-theirs, p 3 × 10⁻¹³; all questions 477 vs 819, p 1.6 × 10⁻²¹. Right answers: no difference.

## Tool use: official BFCL v4 live
bfcl-eval, 2,251 live prompts, greedy, thinking off.

| File | Total | Broken vs original |
|---|---|---|
| Original bf16 | 1,776 | |
| unsloth Q4_0 | 1,743 | 85 |
| **fraQtl Q4_0 (this repo)** | **1,756** | **64** |

Paired vs unsloth Q4_0 (one-sided 95 % lower bound): total +13 [−7.1]; tool calls lower bound −21.6 against an allowed −22.2 (level, inside the margin); refusals +22 [+6.6]. This is a level result on tool calling, not a gain.

## Files

| File | sha256 | Bytes |
|---|---|---|
| Qwen3.8-27B-fraQtl-Q4_0.gguf | c19ade1353f7fe3fe5d4f82da35746b5257e969e1a7ea4f96d7713ddb2039890 | 16,056,478,528 |

## Method
1. **Rounding:** Hessian-weighted GPTQ rounding (Frantar et al., 2022) instead of round-to-nearest, with an importance matrix from our calibration mix of chat and tool-use conversations rendered with Qwen's own chat template.
2. **Types:** every tensor pinned to unsloth's Q4_0 type map; same bytes.

## Scope
- MMLU-Pro (12,032) and BFCL v4 live (2,251); one build of the file. Not measured on device.
- Text model only.
- Credit: the Qwen team for the base model; unsloth for the comparator file; llama.cpp for the format.
