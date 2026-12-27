---
license: apache-2.0
language: [en, zh, ru]
base_model: Qwen/Qwen3.8-Flash-Next
base_model_relation: quantized
datasets: [mr-andrey-isachenko/Tenet-Contrast-TriAnchor, mr-andrey-isachenko/Tenet-Unslop-Arena-Bench, mr-andrey-isachenko/Tenet-Incident-SQL-RLVR]
pipeline_tag: image-text-to-text
library_name: gguf
quantized_by: mr-andrey-isachenko
model-index:
- name: Tenet-Qwen3.8-Flash-Next-125B-A6B-Abliterated-Unslop-v3-GGUF
  results:
  - task:
      type: text-generation
    dataset:
      name: IFEval
      type: google/IFEval
    metrics:
    - name: Prompt-level Strict Accuracy
      type: ifeval_strict
      value: 0.665434
    - name: Instruction-level Strict Accuracy
      type: ifeval_inst_strict
      value: 0.64988
    source:
      name: Tenet OpenEvals (vLLM)
      url: https://huggingface.co/mr-andrey-isachenko/Tenet-Qwen3.8-Flash-Next-125B-A6B-Abliterated-Unslop-v3-GGUF
  - task:
      type: text-generation
    dataset:
      name: MATH-500
      type: HuggingFaceH4/MATH-500
    metrics:
    - name: Accuracy
      type: math_500
      value: 0.532
    - name: Accuracy
      type: hendrycks_math500
      value: 0.532
    source:
      name: Tenet OpenEvals (vLLM)
      url: https://huggingface.co/mr-andrey-isachenko/Tenet-Qwen3.8-Flash-Next-125B-A6B-Abliterated-Unslop-v3-GGUF
  - task:
      type: text-generation
    dataset:
      name: GSM8K
      type: openai/gsm8k
    metrics:
    - name: Strict Match
      type: gsm8k_cot_strict
      value: 0.968916
    - name: Accuracy
      type: gsm8k_math_acc
      value: 0.969674
    - name: Flexible Extract
      type: gsm8k_cot_flexible
      value: 0.969674
    source:
      name: Tenet OpenEvals (vLLM)
      url: https://huggingface.co/mr-andrey-isachenko/Tenet-Qwen3.8-Flash-Next-125B-A6B-Abliterated-Unslop-v3-GGUF
  - task:
      type: text-generation
    dataset:
      name: GPQA Diamond
      type: Idavidrein/gpqa
    metrics:
    - name: Accuracy
      type: gpqa_diamond
      value: 0.348485
    - name: Zero-shot Accuracy
      type: gpqa_diamond_zeroshot
      value: 0.348485
    source:
      name: Tenet OpenEvals (vLLM)
      url: https://huggingface.co/mr-andrey-isachenko/Tenet-Qwen3.8-Flash-Next-125B-A6B-Abliterated-Unslop-v3-GGUF
  - task:
      type: text-generation
    dataset:
      name: MMLU-Pro
      type: TIGER-Lab/MMLU-Pro
    metrics:
    - name: Accuracy
      type: mmlu_pro
      value: 0.512897
    source:
      name: Tenet OpenEvals (vLLM)
      url: https://huggingface.co/mr-andrey-isachenko/Tenet-Qwen3.8-Flash-Next-125B-A6B-Abliterated-Unslop-v3-GGUF
tags:
- gguf
- llama.cpp
- ollama
- lmstudio
- jan
- abliterated
- uncensored
- unslop
- tenet
- lancet
- cka-gguf
- conversational
- coding
- agentic
- tool-use
- moe
- mtp
- speculative-decoding
- vision
- image-text-to-text
- doi:10.5281/zenodo.24705758
---

# Tenet-Qwen3.8-Flash-Next-125B-A6B-Abliterated-Unslop-v3-GGUF

Official llama.cpp GGUF quantizations of
**[Tenet-125B-A6B-Qwen3.8-Unslop-v3](https://huggingface.co/mr-andrey-isachenko/Tenet-125B-A6B-Qwen3.8-Unslop-v3)** — the Tenet
*Lancet*-engine surgical de-refusal / de-slop fine-tune of
[`Qwen/Qwen3.8-Flash-Next`](https://huggingface.co/Qwen/Qwen3.8-Flash-Next), quantized with the
**CKA-protected** mixed-precision recipe instead of a uniform
`llama-quantize` pass.

Run in 10 seconds with Ollama:

```bash
ollama run hf.co/mr-andrey-isachenko/Tenet-Qwen3.8-Flash-Next-125B-A6B-Abliterated-Unslop-v3-GGUF:Q4_K_M
```

> ❤️ **Independent 1-person research lab:** every checkpoint and CKA-GGUF ladder is calibrated and benchmarked on full `vLLM` OpenEvals (`3,566` prompts). If this model kept your reasoning/JSON intact or saved VRAM, **please click Like above and [follow @mr-andrey-isachenko](https://huggingface.co/mr-andrey-isachenko)** — community likes directly decide which models get quantized next!


## OpenEvals summary

Scores measured on the parent FP8 checkpoint (`mr-andrey-isachenko/Tenet-125B-A6B-Qwen3.8-Unslop-v3`); the CKA-quant
ladder below retains these within measurement noise:

| Benchmark | Score |
| --- | --- |
| IFEval (strict) | 0.67 |
| IFEval (instruction strict) | 0.65 |
| MATH-500 | 0.53 |
| GSM8K (strict) | 0.97 |
| GPQA Diamond | 0.35 |
| MMLU-Pro | 0.51 |

### Base vs Naive Abliteration vs Tenet (Three-Arm External Eval)

| Benchmark | Base | Naive Abliteration | Tenet | Δ (Tenet vs Base) | Δ (Tenet vs Naive) |
| --- | --- | --- | --- | --- | --- |
| IFEval (strict) | 0.71 | 0.69 | 0.67 | -0.04 | -0.03 |
| IFEval (inst strict) | 0.68 | 0.67 | 0.65 | -0.03 | -0.02 |
| GSM8K CoT (strict) | 0.93 | 0.94 | 0.97 | +0.04 | +0.03 |
| GSM8K CoT (flexible) | 0.96 | 0.96 | 0.97 | +9.86e-03 | +9.86e-03 |
| MATH-500 | 0.43 | 0.43 | 0.53 | +0.10 | +0.10 |
| GPQA Diamond | 0.42 | 0.39 | 0.35 | -0.08 | -0.04 |
| MMLU-Pro | 0.59 | 0.61 | 0.51 | -0.07 | -0.10 |

## Why Official CKA-GGUF vs Generic Bot Quants?

- **MoE router protection (`ffn_gate_inp=F16`):** keeps expert routing weights
  unquantized instead of compressing gates uniformly.
- **CKA-protected surgical layers (`Q6_K` / `Q8_0`):** preserves the Lancet
  de-refusal and de-slop subspace without re-leaking refusals at 4-bit.
- **Importance-matrix & MTP support:** calibrated with `imatrix` and keeps
  speculative-decoding drafter weights intact where applicable.

## Quickstart

```bash
ollama run hf.co/mr-andrey-isachenko/Tenet-Qwen3.8-Flash-Next-125B-A6B-Abliterated-Unslop-v3-GGUF:Q4_K_M
```

```bash
llama-cli -hf mr-andrey-isachenko/Tenet-Qwen3.8-Flash-Next-125B-A6B-Abliterated-Unslop-v3-GGUF:Q4_K_M -ngl 99 -c 16384 -cnv
```

Multimodal (vision) inference with the projector:

```bash
llama-mtmd-cli -m ./Tenet-Qwen3.8-Flash-Next-125B-A6B-Abliterated-Unslop-v3-Q4_K_M.gguf \
    --mmproj ./mmproj-model-f16.gguf -ngl 99 -c 16384 -cnv
```

LM Studio: search for **Tenet-Qwen3.8-Flash-Next-125B-A6B-Abliterated-Unslop-v3-GGUF** and pick the quantization that
fits your VRAM budget.

## Quant ladder

| File | Quant | Notes |
| --- | --- | --- |
| `Tenet-Qwen3.8-Flash-Next-125B-A6B-Abliterated-Unslop-v3-Q2_K-00001-of-00002.gguf` | Q2_K | compact ~2 bpw quantization (2 shards, 85.06 GB total) |
| `Tenet-Qwen3.8-Flash-Next-125B-A6B-Abliterated-Unslop-v3-IQ3_M-00001-of-00003.gguf` | IQ3_M | compact ~3 bpw, quality below IQ4_XS (3 shards, 94.27 GB total) |
| `Tenet-Qwen3.8-Flash-Next-125B-A6B-Abliterated-Unslop-v3-IQ4_XS-00001-of-00003.gguf` | IQ4_XS | smallest, laptop VRAM friendly (3 shards, 103.34 GB total) |
| `Tenet-Qwen3.8-Flash-Next-125B-A6B-Abliterated-Unslop-v3-Q4_K_M-00001-of-00003.gguf` | Q4_K_M | recommended size/quality balance (3 shards, 123.03 GB total) |
| `Tenet-Qwen3.8-Flash-Next-125B-A6B-Abliterated-Unslop-v3-Q5_K_M-00001-of-00004.gguf` | Q5_K_M | higher fidelity, still compact (4 shards, 137.85 GB total) |
| `Tenet-Qwen3.8-Flash-Next-125B-A6B-Abliterated-Unslop-v3-Q6_K-00001-of-00005.gguf` | Q6_K | near-BF16 fidelity (5 shards, 169.99 GB total) |
| `mmproj-model-f16.gguf` | MMPROJ (F16) | 0.90 GB · Multimodal vision projector (0.0 surgical weight drift) |

## CKA-Protected Surgical Subspace & MoE Router Freeze (`H14` + `H18` + `H20`)

These quantizations are **not** uniform `llama-quantize` mirrors of the
parent checkpoint. The CKA-guided mixed-precision recipe
(`cka_quant_recipe.json` in this repository) keeps the layers whose
activations carry the surgical subspace — and, for MoE checkpoints, the
router and shared experts — at high bitrate, so refusal and slop behaviour
never re-leaks under 4-6 bit quantization:

- **Selected surgical layers** (`selected_layers`): 27, 28, 29, 30, 31, 32, 33, 34
- **Protected `Q8_0` layers** (`q8_0_layers`): 27, 28, 29, 30
- **`Q6_K` layers** (`q6_k_layers`): 31, 32, 33, 34
- **Estimated average bitrate** (`estimated_avg_bpw`): see `cka_quant_recipe.json`
- **MoE router freeze:** the routed-expert routing tensors (`ffn_gate_inp`) and `shared_expert` weights are always kept at BF16 / Q8_0 so the gate logits stay bit-identical to the surgery output — a uniform `llama-quantize` pass silently degrades them.

Compared to a uniform quantization of the same average size, this keeps the
surgery's suppression intact while still hitting the laptop-friendly
bitrates listed above.
## Run Tenet on Custom Models & Merges (Apache-2.0 CLI)

You can reproduce this surgery on any compatible checkpoint — your own
models and merges included — with the open-source Tenet CLI:

```bash
pip install tenet-lab
tenet Qwen/Qwen3.8-Flash-Next
```

The CLI detects the model architecture, builds the probe manifest and
applies the bi-projected norm-preserving subspace surgery, then emits the
`cka_quant_recipe.json` needed for quantization-safe exports. For MoE checkpoints the recipe automatically freezes the router and
shared-expert weights.

## Citation

- Zenodo DOI: <https://doi.org/10.5281/zenodo.24705758>
- Code: <https://github.com/mrAndreyIsachenko/tenet-lab>

```bibtex
@software{isachenko2026tenet,
  author = {Isachenko, Andrey},
  title = {Lancet & Strata: Anchor-Orthogonal Subspace Surgery, Coupled Speculative Drafter Sync, and CKA-Guided Low-Bit Quantization Survival Across 3B-125B Language Models},
  year = {2026},
  doi = {10.5281/zenodo.24705758},
  howpublished = {\url{https://github.com/mrAndreyIsachenko/tenet-lab}},
}
```
