---
title: Gemma 4 31B Abliterated
emoji: 🔓
colorFrom: indigo
colorTo: pink
sdk: gradio
sdk_version: 6.29.1
python_version: '3.12'
app_file: app.py
pinned: false
license: other
short_description: Uncensored Gemma 4 31B chat, 4-bit on ZeroGPU
---

# Gemma 4 31B Abliterated

Chat with `huihui-ai/Huihui-gemma-4-31B-it-abliterated` — an uncensored
(abliterated) version of Google's Gemma 4 31B — running on **ZeroGPU**.

Architecturally identical to `google/gemma-4-31B-it` (same `gemma4` architecture,
60 layers, 5376 hidden, same token ids); only the weights differ.

## Why 4-bit

The 31B checkpoint is **62.6 GB in bf16**. ZeroGPU's default `large` slice is
48 GB, so bf16 does not fit; and `xlarge` (96 GB) costs **2× quota per second**,
which exceeds a free visitor's entire daily allowance for one long turn. So this
Space loads the weights in **4-bit NF4** (~17 GB), which fits `large` with room
for activations and KV cache.

## OpenAI-compatible API

Besides the web UI, this Space serves the **OpenAI API** on the same port, so you
can drive it from Open WebUI, LibreChat, the `openai` Python client, `curl`, or
anything else that speaks that protocol.

```
Base URL : https://markpaulm-gemma-4-12b-abliterated.hf.space/v1
API key  : any non-empty string (not checked)
Model    : huihui-ai/Huihui-gemma-4-12B-it-abliterated
```

Endpoints: `POST /v1/chat/completions` (streaming and non-streaming),
`GET /v1/models`, `GET /health`.

```python
from openai import OpenAI

client = OpenAI(
    base_url="https://markpaulm-gemma-4-12b-abliterated.hf.space/v1",
    api_key="none",
)
resp = client.chat.completions.create(
    model="huihui-ai/Huihui-gemma-4-12B-it-abliterated",
    messages=[{"role": "user", "content": "Hello!"}],
    max_tokens=256,
)
print(resp.choices[0].message.content)
```

```bash
curl https://markpaulm-gemma-4-12b-abliterated.hf.space/v1/chat/completions \
  -H 'Content-Type: application/json' \
  -d '{"model":"gemma","messages":[{"role":"user","content":"Hi"}],"max_tokens":64}'
```

### Open WebUI

Settings -> Connections -> add an OpenAI connection:

- Base URL: `https://markpaulm-gemma-4-12b-abliterated.hf.space/v1`
- API key: anything, e.g. `none`

Then pick the model from the dropdown. Streaming works.

### Notes

- Extra OpenAI fields (`frequency_penalty`, `presence_penalty`, `seed`, `n`,
  `user`) are accepted and ignored rather than rejected, so clients that always
  send them don't error.
- Image/audio content blocks are ignored; this endpoint is text-only.
- **Every API call consumes the same ZeroGPU quota as a UI message**, and free
  accounts get ~5 min/day. Heavy polling will exhaust it fast.

## Features

- Uncensored chat with an optional **reasoning channel** (`Show reasoning`)
- Streaming responses
- Temperature / top-p / top-k / repetition penalty / max tokens, system prompt

## Notes

- **ZeroGPU is shared.** The first call after an idle period pays a cold start
  while ~17 GB of weights stream into VRAM. Visitors spend their own daily GPU
  quota; a free account gets ~5 min/day.
- Text-only UI. The underlying model is multimodal (image/audio/video) — the
  processor is loaded with the full config, but this demo doesn't expose media
  inputs yet.

## Warning

This model's safety filtering has been significantly reduced and it may generate
sensitive, controversial, or inappropriate content. Intended for research and
controlled use. You are responsible for how you use it.
