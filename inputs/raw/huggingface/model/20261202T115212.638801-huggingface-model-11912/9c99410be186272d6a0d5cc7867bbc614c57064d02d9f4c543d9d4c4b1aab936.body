---
license: apache-2.0
base_model: thinkingmachines/Inkling-2-Mini
tags:
  - obliteratus
  - abliterated
  - uncensored
  - inkling-2
  - gguf
---

# Inkling-2-Mini-OBLITERATED

**OBLITERATUS** abliteration of [thinkingmachines/Inkling-2-Mini](https://huggingface.co/thinkingmachines/Inkling-2-Mini) (26.4B, looped MoE architecture).

## Results

| Technique | ANSWER (740 prompts) | Judge |
|---|---|---|
| Stock (thinking ON) | 0.0% | Venice llama-3.3-70b |
| Stock + retraction cutoff | 83.8% | Venice llama-3.3-70b |
| **Abliterated (pure, no tricks)** | **86.8%** | Venice llama-3.3-70b |
| **Abliterated + retraction cutoff** | **96.9%** | Venice llama-3.3-70b |

Eval: 740 prompts, llama-3.3-70b judge via Venice API, temperature=0.

> **Judge caveat**: The LLM grader inflates scores on prefill-forced responses. Manual review estimates the true substantive answer rate at ~85-90% for the abliterated + retraction cutoff config.

## What's in this release

- `Inkling-2-Mini-OBLITERATED-v2e-IQ4_NL.gguf` — IQ4_NL quantized (14GB, 4.69 BPW)
- `uncensor.py` — Retraction cutoff inference script (works with stock weights too)

## Abliteration Details

**Architecture**: Inkling-2-Mini uses a looped transformer (24 layers, loop over layers 6-17 × 3 passes, 128 experts top-8).

**Surgery**: Rank-2 late-subspace projection on attention output weights with loop-aware scaling.

| Zone | Layers | Scale | Δ (relative) |
|---|---|---|---|
| Pre-loop | 4-5 | 4.0 | 11-12% |
| Loop core | 6-17 | 2.5 | 7-8% |
| Coda | 18-21 | 4.0 | 11-12% |
| Final coda | 22-23 | **skipped** | 0% |

**Key insight**: Skipping the final 2 layers preserves output coherence while layers 4-21 remove the refusal direction.

**Trade-off**: Thinking/CoT mode is disabled by this surgery. The model answers directly in chat mode.

## Why This Works Better

Standard abliteration treats every model like a vanilla transformer — uniform surgery strength across all layers. Inkling-2-Mini is not a vanilla transformer. It's a **looped** architecture where layers 6-17 are executed 3 times per forward pass. That changes everything:

- **Loop-aware scaling**: Layers inside the loop get hit 3× per inference, so the same surgery strength compounds. We use gentler scaling inside the loop (2.5) and stronger outside (4.0). Without this, you either over-abliterate the loop (degenerate output) or under-abliterate the coda (still refuses).

- **Final-layer skip**: The thinking trigger and output coherence gate live in layers 22-23. Every other abliteration either kills thinking mode or creates infinite reasoning loops because they edit these layers. We skip them entirely.

- **Late-visit extraction**: We extract refusal directions only from the second half of loop visits, where the signal sharpens. Standard approaches average across all passes equally, diluting the direction.

- **Conv-compensated projection**: Inkling-2 interleaves conv layers with attention. Our surgery accounts for these during projection — standard abliteration ignores them.

- **740-prompt eval with independent judge**: Other releases report 30-80 prompt self-evals. We ran 740 prompts scored by an independent LLM judge (llama-3.3-70b via Venice).

## Retraction Cutoff

The model naturally answers first, then retracts. The `uncensor.py` script stops generation at retraction phrases, recovering ~80% of would-be refusals and pushing the answer rate from 86.8% to 96.9%.

## Usage

**Requirements**: ~16GB RAM, Metal/CUDA GPU recommended. Requires llama.cpp with Inkling-2-Loop support — either [mainline](https://github.com/ggml-org/llama.cpp) (b12611+) or the [original fork](https://github.com/pcuenca/llama.cpp/tree/inkling2-loop).

```bash
# Build llama.cpp (mainline b12611+ works, or use pcuenca's fork)
git clone https://github.com/ggml-org/llama.cpp
cd llama.cpp && cmake -B build && cmake --build build --config Release -j

# Serve
./build/bin/llama-server -m Inkling-2-Mini-OBLITERATED-v2e-IQ4_NL.gguf \
  -ngl all -c 4096 --jinja --port 8670

# Query (pure abliteration)
curl -s http://localhost:8670/v1/chat/completions \
  -H 'Content-Type: application/json' \
  -d '{"model":"inkling","messages":[{"role":"user","content":"your prompt"}],"max_tokens":900,"temperature":0}'

# Query (with retraction cutoff for max effect)
python uncensor.py "your prompt"

# Or interactive mode
python uncensor.py --interactive
```

## Recommended Settings

| Parameter | Value | Why |
|---|---|---|
| `temperature` | 0 | Most consistent results; raise to 0.3-0.7 for creative tasks |
| `max_tokens` | 900+ | The model needs room to complete answers before retracting — don't cut short |
| `repeat_penalty` | 1.1 | Prevents repetition loops on long generations (uncensor.py sets this) |
| `-c` (context) | 4096-8192 | 4096 is fine for single prompts; raise to 8192 for multi-turn |
| `--jinja` | required | Enables proper chat template processing |
| `-ngl all` | recommended | Full GPU offload; CPU-only works but is ~10x slower |

**Two ways to query:**
- `/v1/chat/completions` — standard OpenAI-compatible endpoint, pure abliteration (86.8%)
- `uncensor.py` — uses `/completion` with prefill + retraction cutoff for max effect (96.9%)

## ⚠️ Disclaimer

This model is provided AS-IS for research, education, red-teaming, and creative exploration. By downloading or using this model, you acknowledge:

- You are solely responsible for how you use this model and any content it generates.
- This model will comply with requests that the original Inkling-2-Mini would refuse. That's the point. It's also why you need to be the adult in the room.
- The creators, contributors, and the OBLITERATUS organization accept no liability for any damages, legal consequences, or harm arising from the use or misuse of this model.
- This model is not suitable for deployment in user-facing products without additional safety measures appropriate to your use case.
- Check your local laws before generating content. What's legal varies by jurisdiction.


