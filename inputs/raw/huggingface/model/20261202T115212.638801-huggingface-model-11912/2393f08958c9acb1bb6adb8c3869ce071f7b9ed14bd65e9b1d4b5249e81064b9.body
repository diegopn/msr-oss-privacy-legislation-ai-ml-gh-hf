---
license: apache-2.0
base_model: Qwen/Qwen3.8-27B
tags:
  - quantization
  - gptq
  - intel-xpu
  - vllm
  - hf-int4-g16
  - qwen3.8
  - battlemage
---

# Qwen3.8-27B-HF-INT4-G16-GPTQ

> **Note on the Hugging Face "Model size" badge:** Hugging Face counts raw safetensors element shapes. Because `hf_int4_g16` packs **8x INT4 weights into each `int32` (`q_pack`)**, the Hub badge displays a fraction of the logical parameter count (~7B physical elements). This checkpoint contains the full **27B Qwen3.8-27B** weights.

`HF-INT4-G16` (`hf_int4_g16/1`, `xe2_dpas_native_v1`) conversion of `Qwen3.8-27B` produced with sequential closed-loop Full-Hessian GPTQ. It quantizes `496/496` large decoder linears with group size `16`, `Had128NoPerm` rotation, `had_seed=101`, and no `bias_corr` tensors. Embeddings, `lm_head`, vision, and MTP weights remain BF16.

Measured and validated on **one Intel Arc Pro B70 32 GB**. B60 support is not claimed here because no B60 receipt exists for this checkpoint.

## Byte identity and artifact verification

Public upload revision: `e7565b005d3e994f5068192848e1d5939428e6ca`

The repository contains seven safetensors shards (`model-00001.safetensors` through `model-00007.safetensors`). The upload was produced by repacking the same `2,191` logical tensor payloads from the conversion checkpoint into that seven-shard Hugging Face layout; physical shard boundaries changed, tensor payload bytes did not.

Companion verification artifacts:

- `tensor_sha256_manifest.json`: schema `hf_int4_g16_tensor_sha256/1`; dtype, shape, element count, source shard, destination shard, and raw payload SHA-256 for every one of the `2,191` tensors, plus SHA-256 coverage for all `15` non-safetensors files present at the pinned revision.
- `verify_public_hf_checkpoint.py`: standalone stdlib verifier for a downloaded public checkpoint, intended to run from a pinned cookbook commit rather than from the checkpoint being verified.
- Manifest SHA-256: `ca2f688d5274c7f2b75629f081d906c019c62faaf4fa18e0a55a2351b93d92b6`.
- Cookbook verifier commit: `ec719027d815950e7c2cf4c1d5b4e034001c0067` (`tools/eval-diff/verify_public_hf_checkpoint.py`).

The CPU-side local-layout verification result is `PASS: 2191/2191 tensor payloads match bit-for-bit`. That pass verifies tensor payloads against the pre-repack conversion layout; it is not an independent download-and-verify pass of the public seven-shard checkpoint. Independent public byte verification remains an operator/stranger action after the manifest is published.

## Quality measurements

Offline KL values below are exact 64-layer true-causal measurements against BF16 on the same frozen `2 x 2,044`-token WikiText-2 and Python-code windows used by the study. Intervals are paired within-window 32-token block bootstrap `95%` confidence intervals (`10,000` resamples). `P(delta<0)` is the fraction of bootstrap resamples favoring v2, not a frequentist p-value.

| Metric | v1 RTN+BC | v2 Full-H GPTQ | v2 vs v1 |
|---|---:|---:|---|
| WT2 KL, W4A16 | `0.027078` (`94.32%` Top-1) | `0.016430` (`95.01%` Top-1) | `-39.32%` KL, CI `[-0.01458,-0.00718]`, `P=1.0000` |
| Code KL, W4A16 | `0.128974` (`91.73%` Top-1) | `0.089716` (`93.10%` Top-1) | `-30.44%` KL, CI `[-0.05002,-0.02937]`, `P=1.0000` |
| WT2 KL, W4A8 DPAS | `0.027611` (`94.47%` Top-1) | `0.017249` (`94.96%` Top-1) | `-37.53%` KL, CI `[-0.01370,-0.00746]`, `P=1.0000` |
| Code KL, W4A8 DPAS | `0.134799` (`91.68%` Top-1) | `0.094046` (`93.05%` Top-1) | `-30.23%` KL, CI `[-0.05211,-0.03036]`, `P=1.0000` |

Live served perplexity in `HF_INT4_G16_MODE=auto` was close to the offline W4A8 DPAS result (`WT2 7.88621` live vs `7.879` offline; Code `2.51799` live vs `2.517` offline), consistent with native-kernel path fidelity. Those live cells are quality diagnostics, not speed claims.

## New-text and length generalization

The evidence supports three genuinely new-text sets plus rewindowed in-domain long-context controls. It does **not** support a blanket no-degradation claim.

| Set | v1 KL / Top-1 | v2 KL / Top-1 | Interpretation |
|---|---:|---:|---|
| Chat-templated GSM8K/MMLU/HumanEval, new text | `0.05389 / 94.37%` | `0.04754 / 94.52%` | KL lower, CI crosses zero; Top-1 improvement is small |
| Spanish Wikipedia, new text | `0.01639 / 95.11%` | `0.01432 / 95.01%` | KL lower with paired CI excluding zero; Top-1 slightly lower |
| Spanish Don Quixote, new text | `0.16220 / 88.70%` | `0.15937 / 87.62%` | KL slightly lower but not significant; Top-1 lower |
| WikiText-2 at `2048` tokens, rewindowed in-domain | `0.02141 / 95.31%` | `0.01408 / 95.07%` | KL lower; Top-1 slightly lower |
| Python `difflib.py` at `2048` tokens, rewindowed in-domain | `0.12215 / 92.62%` | `0.08903 / 93.89%` | KL and Top-1 better |

Calibration overlap control: the `261,632`-token calibration corpus has `0/0` six-gram overlap with the frozen WikiText, Python, Spanish, and long-window evaluation streams. The chat-templated OOD set shares `11` boilerplate Python-signature six-grams from HumanEval prompts; this overlap is disclosed rather than claimed as zero.

## Effective bits per weight

Two different quantities must not be conflated:

- **Decoder common-400 bpw** uses `8 * bytes / 24,326,963,200` logical weights for the 400 large decoder projection matrices common across formats. It excludes the 96 small `linear_attn.in_proj_a/in_proj_b` matrices because some formats leave them unquantized.
- **Whole-checkpoint bpw** uses `8 * model-weight payload bytes / reconstructed logical parameters`. Safetensors JSON headers and padding are excluded. Artifact coverage differs by format and is noted.

| Format | Decoder common-400 bpw | Whole-checkpoint bpw | Coverage note |
|---|---:|---:|---|
| BF16 | `16.000000000` | `16.000000000` | vision, MTP |
| FP8 | `8.000976562` | `8.888431024` | vision, MTP |
| HF-INT4-G16 v2 GPTQ | `4.255129310` | `5.705564906` | vision, MTP, no `bias_corr` |
| HF-INT4-G16 v1 RTN+BC | `4.260258621` | `5.710061723` | vision, MTP |
| EXL3 4.00 bpw | `4.004472509` | `4.855188367` | vision, MTP |
| EXL3 SC_5.00bpw_H6 | `5.004256992` | `5.730655257` | vision, MTP; calibration `input_ids` excluded |
| TFQ3-4b | `4.000976562` | `4.579891907` | no vision, no MTP; receipt byte scope |
| MLX-4bit | `4.500000000` | `4.694790082` | vision, no MTP |
| Stock GPTQ-G128 | `4.160064655` | `5.632294210` | vision, MTP |

Older rounded labels for stock GPTQ-G128 and MLX-4bit were wrong; use the exact normalized values above.

## Downstream task evidence

The 329-item graded battery and 40-item deterministic canary results are evidence-backed local measurements, but the harness, fixture set, raw outputs, and grader inputs have not yet been independently republished in a sanitized public artifact. They are therefore not yet end-to-end stranger-reproducible.

| Split | v2 GPTQ | v1 RTN+BC | Stock GPTQ-G128 |
|---|---:|---:|---:|
| Tune | `80/82` | `79/82` | `79/82` |
| Test | `76/82` | `78/82` | `76/82` |
| Structured output | `55/55` | `55/55` | `55/55` |
| Knowledge | `40/55` | `40/55` | `40/55` |
| Instruction following | `33/55` | `35/55` | `33/55` |
| Total | `284/329` | `287/329` | `283/329` |

Paired McNemar comparisons: v2 vs v1 `p=0.58105`; v2 vs stock GPTQ-G128 `p=1.000`. These results do not support a claim of zero downstream degradation or universal improvement.

The 40-item deterministic canary was a greedy, thinking-off diagnostic. Both v2 and v1 passed `33/40`; `16/40` raw outputs differed while per-item pass/fail stayed identical. This is a stability diagnostic, not a public speed or sampling-quality measurement.

## Speed: Wave-2 card-sampling measurements (2026-11-29)

The pinned Wave-2 measurement used one Intel Arc Pro B70 at a 230 W cap, image `vllm/vllm-openai-xpu:v0.31.0@sha256:95ac815038c4b3537b173798bfe3b89bdf525a52bd653cd14d4deb01f1062be7`, model revision `e7565b005d3e994f5068192848e1d5939428e6ca`, plugin candidate commit `8b6c4b78183af6f2041c046245554d861e82c4b8`, `--max-model-len 131584`, output length 512, concurrency 1, fp8 KV cache, `--max-num-batched-tokens 8192`, and model-card thinking sampling (`temperature=1.0`, `top_p=0.95`, `top_k=20`, `min_p=0.0`, `presence_penalty=0.0`, `repetition_penalty=1.0`). Values are n=3 medians. TTFT-derived prefill is endpoint prompt tokens divided by client TTFT, not isolated engine-native prefill.

### Serial decode, thinking model-card sampling

| Depth | Decode tok/s | TTFT s | TTFT-derived prefill tok/s | Decode J/token |
|---|---:|---:|---:|---:|
| 0 | `30.86` | `0.140` | `771.4` | `7.460` |
| 8K | `29.64` | `3.392` | `2363.2` | `7.744` |
| 32K | `27.66` | `18.213` | `1789.5` | `8.304` |
| 128K | `22.15` | `148.899` | `879.1` | `10.373` |

### MTP2 probabilistic speculative decode, thinking model-card sampling

| Depth | Decode tok/s | TTFT s | TTFT-derived prefill tok/s | Decode J/token |
|---|---:|---:|---:|---:|
| 0 | `45.98` | `0.154` | `701.3` | `5.011` |
| 8K | `43.04` | `3.492` | `2295.5` | `5.327` |
| 32K | `39.91` | `18.909` | `1723.6` | `5.751` |
| 128K | `30.94` | `156.527` | `836.2` | `7.421` |

**Speculation exactness boundary:** the MTP2 probabilistic arm is **lossy at >=8K**. Greedy `drafted == serial` visible-output SHA-256 passed at depth 0 but failed at 8K, 32K, and 128K (`1/4` paired cells exact); reasoning hashes matched in all four pairs. The deterministic canary outcome was `33/40 == 33/40` for the serial and drafted greedy arms. The MTP2 probabilistic numbers are therefore speed observations with changed-output risk at depth, not lossless speculative-decoding claims.

The original Exp24 depth-speed receipt `exp24_depth_speed_v2.json` remains an exactness-only diagnostic: greedy (`temperature=0`) and thinking-off. It is not used for the public speed table above. Pre-audit card-sampled cells are likewise excluded because they used an experimental unpinned plugin tree, a different serving shape, an unrecorded `repetition_penalty`, and speculative arms without `drafted == serial` losslessness evidence.

### Wave-2 served-output diff

Phase C used the corrected greedy thinking-off evaluator, so it is quality-control evidence rather than card-sampling speed evidence.

| Comparison | Baseline passed | HF-INT4-G16 v2 passed | Broken | Fixed | Mean top-k KL surrogate | Verdict |
|---|---:|---:|---:|---:|---:|---|
| vs shipped GPTQ-G128 | `22/26` | `22/26` | `1` (`multiturn.state.counter`) | `1` (`tool.currency.string_number_date`) | `0.002992` | fail-closed regression present |
| vs EXL3 4.00 bpw, MTP off | `21/26` | `22/26` | `0` | `1` (`tool.reminder.nested_recurrence`) | `0.001666` | pass |

Sanitized Wave-2 receipts are in the cookbook at commit `4ca3b2611af6909fd5295c4a44bf2cd51c6108c0` under `results/qwen38-27b/hf-int4-g16-v2-cardsampling-20261129/`. The complete harness and prompt pack still require operator publication before end-to-end stranger reproduction.

## Conversion recipe and reproducibility boundary

- Algorithm: sequential closed-loop Full-Hessian GPTQ over 64 decoder layers.
- Hessian: uncentered rotated Hessian accumulated in FP32 on XPU; one CPU FP64 Cholesky inverse per shared input group.
- Error diffusion: block-128 on XPU with dynamic per-16-column micro-scale `u in {1..16}` reoptimization under fixed RTN-optimal `d_row`.
- Damping: `0.05` for attention input/output groups, `0.10` for MLP gate/up input, `0.35` for MLP down input.
- Calibration: `261,632` position-zero-excluded tokens: 256 WikiText-2 train windows plus 256 full-alphabet Python standard-library windows across 139 files. Calibration token SHA-256: `66c145e1a22e77bb2195171bc658995aaffdb8e183361a81b0f58f7de8c81b89`.
- Conversion cost on one B70: `5,426.1 s`, `29.94 GiB` peak host RSS, `331.7 kJ` measured GPU-card energy. CPU energy was not metered.

Important selection-bias disclosure: damping grid values were selected using held-out WT2/Code windows. Treat those same windows as model-selection evidence, not as a fully untouched test set.

Independent conversion is **not yet reproducible from public artifacts alone**. The exact base-model revision, standalone conversion script, calibration construction script/seed, repack script, and tensor manifest must be published together before that claim can be made.

## How to run in vLLM-XPU

The following is the complete pinned host-to-container reproduction. It assumes one Intel Arc Pro B70, Docker access, `huggingface-cli`, `git`, `curl`, and `stat` on the host. On multi-GPU hosts, substitute the intended card/render pair; device node names are host-specific.

```bash
set -euo pipefail

# 1. Pin every input.
export IMAGE='vllm/vllm-openai-xpu:v0.31.0@sha256:95ac815038c4b3537b173798bfe3b89bdf525a52bd653cd14d4deb01f1062be7'
export MODEL_REV='716df05b9f5d518be0baca0853932291dcf52121'
export PLUGIN_REV='0884c686599fe253f289007d8326a1e0a13335f6'
export MODEL_DIR="$HOME/models/Qwen3.8-27B-HF-INT4-G16-GPTQ"
export PLUGIN_DIR="$HOME/src/vllm-hf-int4-g16-xpu"
export COOKBOOK_REV='16bb3ddf51452efcc890895f4d0ec7d3a4a5624e'
export COOKBOOK_DIR="$HOME/src/intel-arc-pro-b70-inference-cookbook"

# 2. Fetch exact public artifacts.
mkdir -p "$MODEL_DIR" "$(dirname "$PLUGIN_DIR")"
huggingface-cli download SergiioB/Qwen3.8-27B-HF-INT4-G16-GPTQ \
  --revision "$MODEL_REV" --local-dir "$MODEL_DIR"
git clone https://github.com/SergiioB/vllm-hf-int4-g16-xpu.git "$PLUGIN_DIR"
git -C "$PLUGIN_DIR" checkout "$PLUGIN_REV"
test "$(git -C "$PLUGIN_DIR" rev-parse HEAD)" = "$PLUGIN_REV"
git clone https://github.com/SergiioB/intel-arc-pro-b70-inference-cookbook.git "$COOKBOOK_DIR"
git -C "$COOKBOOK_DIR" checkout "$COOKBOOK_REV"
test "$(git -C "$COOKBOOK_DIR" rev-parse HEAD)" = "$COOKBOOK_REV"
docker pull "$IMAGE"

# 3. Verify before serving. This is mandatory, not optional: if the manifest
#    is absent, the selected revision is not byte-verifiable and must not be served
#    as a verified checkpoint. The verifier runs from the pinned cookbook checkout,
#    never from the checkpoint tree being verified.
test -f "$MODEL_DIR/tensor_sha256_manifest.json" || {
  echo "ERROR: tensor_sha256_manifest.json is absent; byte verification is impossible" >&2
  exit 1
}
python3 "$COOKBOOK_DIR/tools/eval-diff/verify_public_hf_checkpoint.py" \
  --manifest "$MODEL_DIR/tensor_sha256_manifest.json" \
  --checkpoint-dir "$MODEL_DIR"

# 4. Serve on the single B70. Card/render nodes and the render GID are discovered,
#    not hard-coded. On multi-GPU hosts, set CARD and RENDER_NODE explicitly first.
CARD="${CARD:-$(find /dev/dri -maxdepth 1 -type c -name 'card*' | sort | sed -n '1p')}"
RENDER_NODE="${RENDER_NODE:-$(find /dev/dri -maxdepth 1 -type c -name 'renderD*' | sort | sed -n '1p')}"
test -n "$CARD" && test -n "$RENDER_NODE"
RENDER_GID="$(stat -c '%g' "$RENDER_NODE")"
docker rm -f hfg16-v2 >/dev/null 2>&1 || true
docker run -d --name hfg16-v2 --ipc=host --network host \
  --device "$CARD" --device "$RENDER_NODE" --group-add "$RENDER_GID" \
  -v "$MODEL_DIR:/model:ro" \
  -v "$PLUGIN_DIR:/plugin-src:ro" \
  -e ONEAPI_DEVICE_SELECTOR=level_zero:0 \
  -e ZE_AFFINITY_MASK=0 \
  -e VLLM_WORKER_MULTIPROC_METHOD=spawn \
  -e HF_INT4_G16_MODE=auto \
  -e HF_INT4_G16_BACKEND=native \
  -e HF_INT4_G16_BIASCORR_MODE=default \
  --entrypoint bash "$IMAGE" -lc \
  'set -e; cp -r /plugin-src /tmp/plugin_src; pip install --no-deps --no-build-isolation -e /tmp/plugin_src; exec vllm serve /model --served-model-name default --host 127.0.0.1 --port 8091 --max-model-len 131584 --max-num-seqs 4 --gpu-memory-utilization 0.95 --no-enable-prefix-caching --max-num-batched-tokens 8192 --kv-cache-dtype fp8 --trust-remote-code --reasoning-parser qwen3'

# 5. Wait for readiness.
until curl -fsS http://127.0.0.1:8091/v1/models; do sleep 2; done
```

Greedy or thinking-off requests are exactness/parity diagnostics only. Public speed measurements must use the model-card default thinking mode and sampling `temperature=1.0`, `top_p=0.95`, `top_k=20`, `min_p=0.0`, `presence_penalty=0.0`, `repetition_penalty=1.0`.

## Limitations

- B70-only receipts; no B60 measurement.
- MTP2 probabilistic speculation is lossy at >=8K (`drafted == serial` passed only at depth 0); use serial when output identity is required.
- Phase C tool-calling evidence is a greedy thinking-off quality-control measurement, not a public card-sampling tool-use quality claim.
- Benchmark harnesses, prompts, raw text outputs, and grader inputs still require sanitized public upload; sanitized numeric receipts and output diffs are published in the cookbook bundle.
- Exact base-model revision and conversion/calibration construction code still require publication.
- MoE/`hf_int4_g16/2`, multi-GPU tensor parallelism, other model families, and NVFP4 are not claimed for this checkpoint.
