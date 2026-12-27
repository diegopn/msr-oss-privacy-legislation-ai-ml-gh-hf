---
license: apache-2.0
base_model: omlab/VLX-Seek-1.5-10B
library_name: ggml
tags:
- vlx-seek
- ggml
- object-detection
- grounding
- multimodal
- vlm
- zero-shot-object-detection
- quantization
language:
- en
- zh
pipeline_tag: image-text-to-text
---

# VLX-Seek 1.5-10B — GGUF weights (C++/GGML inference)

Converted [GGUF](https://github.com/ggml-org/ggml) weights for
[omlab/VLX-Seek-1.5-10B](https://huggingface.co/omlab/VLX-Seek-1.5-10B),
running on the C++17/GGML port in
[Asher-1/VLX-Seek-GGML](https://github.com/Asher-1/VLX-Seek-GGML) — a
full-chain, **Python-free** inference runtime (WeDetect-Uni proposals ->
Qwen3.5-VL main tower -> C-RADIOv4 aux tower + SimpleFPN -> HFRE region
encoding -> Qwen3.5 LLM).

Greedy generation is **token-identical** to the official python backend on
cpu/cuda/vulkan for the f16 and q8_0 tiers.

## Files

| File | Component | Precision | Size |
|---|---|---|---|
| `vlx-10b-llm-f16.gguf` | Qwen3.5 10B LLM (`qwen35` arch) | f16 (bit-exact for the bf16 checkpoint) | 17.9 GB |
| `vlx-10b-llm-q8_0.gguf` | Qwen3.5 10B LLM | q8_0 | 9.5 GB |
| `vlx-vision-10b-f16.gguf` | merged vision stack: main tower + SimpleFPN + C-RADIOv4 aux (708 tensors) | f16 | 2.02 GB |
| `vlx-vision-10b-q8_0.gguf` | merged vision stack | q8_0 | 1.35 GB |
| `wedetect-base-uni-f32.gguf` | WeDetect-Uni proposal detector | **f32 (required)** | 431 MB |
| `wedetect-base-uni-f16.gguf` | WeDetect-Uni | f16 (gate artifact) | 218 MB |
| `wedetect-base-uni-q8_0.gguf` | WeDetect-Uni | q8_0 (gate artifact) | 118 MB |
| `synth-radio-f32.gguf` | synthetic topology fixture (regression entry point, not a model) | f32 | 1 MB |

Runtime needs exactly three files: the detector (f32, always), the vision
stack and the LLM. The proposal detector stays f32 because its box set feeds
the LLM — q8_0/f16 change which boxes are proposed.

## Quick start (no Python required at inference time)

```bash
git clone --recursive https://github.com/Asher-1/VLX-Seek-GGML
cmake -S cpp_ggml -B cpp_ggml/build-cuda -DGGML_CUDA=ON -DCMAKE_BUILD_TYPE=Release
cmake --build cpp_ggml/build-cuda --parallel 8

# place the downloaded GGUF files in cpp_ggml/models/gguf/, then:
./cpp_ggml/build-cuda/vlx-cli run --device cuda \
  --image-path demo/demo_image.jpg --task detection --text "orange; apple"
```

The C API (`cpp_ggml/include/vlx/vlx_seek_capi.h`) exposes the same pipeline
as a stable C ABI for embedding (AICore-style task layer).

## Accuracy vs the official python backend (RTX 4090, greedy)

Greedy token identity is verified per benchmark case against
`omlab/VLX-Seek-1.5-10B` inference.py; three-way float gates are judged by an
official f32 run. Full methodology and per-case evidence:
[benchmarks/README.md](https://github.com/Asher-1/VLX-Seek-GGML/tree/main/cpp_ggml/benchmarks).

### End-to-end latency, every backend and precision

![latency matrix](https://raw.githubusercontent.com/Asher-1/VLX-Seek-GGML/main/cpp_ggml/benchmarks/charts/latency_matrix.png)

- **decode**: every C++ GPU tier is faster than the python backend —
  CUDA q8_0 93.3 / Vulkan q8_0 90.7 / CUDA f16 54.5 / Vulkan f16 52.1 vs
  python 42.9 tok/s (2.2x at q8_0).
- **first-token latency**: CUDA q8_0 sits at 1.04x of the python TTFT
  (113 vs 109 ms steady state); f16 tiers at 1.46x. CPU is not a latency
  target (prefill-dominated). The hfre stage is a fused CUDA RoIAlign
  consuming GPU-resident levels (38 -> ~19 ms).

### Decode throughput

![decode](https://raw.githubusercontent.com/Asher-1/VLX-Seek-GGML/main/cpp_ggml/benchmarks/charts/decode_tok_s.png)

### First-token latency, stage breakdown

![ttft](https://raw.githubusercontent.com/Asher-1/VLX-Seek-GGML/main/cpp_ggml/benchmarks/charts/latency_ttft_bar.png)

## Qualitative results (C++ vs official python, identical prompts)

Each panel: left = C++ (GGML), right = official python, both rendered by the
official `visualize_result_boxes` (red width-3 boxes + label text). Boxes and
labels match at 0.0 px delta on every matching case.

| Cats | Crosswalk | E-bike riders |
|---|---|---|
| ![cats](https://raw.githubusercontent.com/Asher-1/VLX-Seek-GGML/main/cpp_ggml/benchmarks/charts/case_000000039769_detection_cpp_py.png) | ![crosswalk](https://raw.githubusercontent.com/Asher-1/VLX-Seek-GGML/main/cpp_ggml/benchmarks/charts/case_crosswalk_pedestrians_detection_cpp_py.png) | ![ebike](https://raw.githubusercontent.com/Asher-1/VLX-Seek-GGML/main/cpp_ggml/benchmarks/charts/case_ebike_riders_detection_cpp_py.png) |

| Traffic | Water bottles | Kitchen |
|---|---|---|
| ![traffic](https://raw.githubusercontent.com/Asher-1/VLX-Seek-GGML/main/cpp_ggml/benchmarks/charts/case_street_traffic_detection_cpp_py.png) | ![bottles](https://raw.githubusercontent.com/Asher-1/VLX-Seek-GGML/main/cpp_ggml/benchmarks/charts/case_water_bottles_table_detection_cpp_py.png) | ![kitchen](https://raw.githubusercontent.com/Asher-1/VLX-Seek-GGML/main/cpp_ggml/benchmarks/charts/case_kitchen_modern_detection_cpp_py.png) |

More cases (official demo images, grounding, 12-person group photo):
[charts directory](https://github.com/Asher-1/VLX-Seek-GGML/tree/main/cpp_ggml/benchmarks/charts).

## Numerical criteria per precision

- **Token identity (hard constraint, every tier)**: greedy generation must
  emit the exact same tokens as the official release.
- **f16/f32**: three-way noise ratio <= 1.0 vs the official bf16 run, judged
  by an official f32 referee.
- **q8_0**: separate quantized tier — token identity plus a looser three-way
  band (ratio <= 2.5); per-stage ratios land at 0.8-2.0 in practice.
- Edge cases where near-tied candidates flip one greedy token on long
  generations are documented per benchmark case (see the benchmarks README).

## Conversion

Converters for every stage live in
[cpp_ggml/scripts](https://github.com/Asher-1/VLX-Seek-GGML/tree/main/cpp_ggml/scripts)
(one-time python+torch usage; inference itself needs no python):
`convert_wedetect_to_gguf.py`, `convert_vision_to_gguf.py` +
`convert_mmproj_to_gguf.py` + `convert_fpn_to_gguf.py` +
`merge_vision_gguf.py`, `prepare_llm_hf.py` + `run_llm_convert.py`.

## Acknowledgements

- [om-ai-lab/VLX-Seek](https://github.com/om-ai-lab/VLX-Seek) — the model and
  the official python pipeline
- [ggml-org/ggml](https://github.com/ggml-org/ggml) and
  [ggml-org/llama.cpp](https://github.com/ggml-org/llama.cpp) — the inference
  runtimes
- The AICore task-layer convention of
  [CloudViewer/ACloudViewer](https://github.com/CloudViewer/ACloudViewer)
