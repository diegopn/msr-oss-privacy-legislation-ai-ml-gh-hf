---
license: apache-2.0
license_link: https://huggingface.co/Qwen/Qwen3.5-2B/blob/main/LICENSE
base_model: Qwen/Qwen3.5-2B
base_model_relation: quantized
library_name: gguf
pipeline_tag: image-text-to-text
tags:
- qwen
- qwen3.5
- gguf
- llama.cpp
- function-calling
- vision
model-index:
- name: Qwen3.5-2B-Artemis-GGUF
  results:
  - task:
      type: text-generation
      name: Text generation
    dataset:
      type: gorilla-llm/Berkeley-Function-Calling-Leaderboard
      name: BFCL live
    metrics:
    - type: tool_calls_right
      value: 184
      name: Tool calls (of 258)
    source:
      name: TurinTech
      url: https://huggingface.co/turintech/Qwen3.5-2B-Artemis-GGUF#results
  - task:
      type: text-generation
      name: Text generation
    dataset:
      type: openai/gsm8k
      name: GSM8K, last 250
    metrics:
    - type: gsm8k_right
      value: 190
      name: Correct (of 250)
    source:
      name: TurinTech
      url: https://huggingface.co/turintech/Qwen3.5-2B-Artemis-GGUF#results
  - task:
      type: text-generation
      name: Text generation
    dataset:
      type: TIGER-Lab/MMLU-Pro
      name: MMLU-Pro sample
    metrics:
    - type: mmlu_pro_right
      value: 69
      name: Correct (of 280)
    source:
      name: TurinTech
      url: https://huggingface.co/turintech/Qwen3.5-2B-Artemis-GGUF#results
  - task:
      type: text-generation
      name: Text generation
    dataset:
      type: google/IFEval
      name: IFEval
    metrics:
    - type: ifeval_followed
      value: 374
      name: Followed (of 539)
    source:
      name: TurinTech
      url: https://huggingface.co/turintech/Qwen3.5-2B-Artemis-GGUF#results
---

<!-- v2-header:start -->
<div align="center">

<a href="https://www.turintech.ai"><img src="https://huggingface.co/turintech/Qwen3.5-2B-Artemis-GGUF/resolve/main/assets/turintech-logo-v2.png" width="360" alt="TurinTech"></a>

<em>TurinTech models, built with Artemis</em>

<h3 align="center" style="justify-content: center;">Qwen3.5 2B for local tool calls, maths and instructions on a small GPU</h3>

<div style="display: flex; flex-wrap: wrap; justify-content: center; align-items: center; gap: 6px;">
<a href="https://www.turintech.ai"><img src="https://huggingface.co/turintech/Qwen3.5-2B-Artemis-GGUF/resolve/main/assets/buttons/artemis.png" width="84" alt="Artemis"></a>
<a href="https://huggingface.co/turintech"><img src="https://huggingface.co/turintech/Qwen3.5-2B-Artemis-GGUF/resolve/main/assets/buttons/other-models.png" width="122" alt="Other TurinTech models on Hugging Face"></a>
<a href="https://ollama.com/turintech/qwen3.5-2b-artemis"><img src="https://huggingface.co/turintech/Qwen3.5-2B-Artemis-GGUF/resolve/main/assets/buttons/ollama.png" width="78" alt="Run it with Ollama"></a>
<a href="https://lmstudio.ai/turintech/qwen3.5-2b-artemis"><img src="https://huggingface.co/turintech/Qwen3.5-2B-Artemis-GGUF/resolve/main/assets/buttons/lm-studio.png" width="99" alt="Run it in LM Studio"></a>
<a href="https://discord.gg/5mCDSyU9sT"><img src="https://huggingface.co/turintech/Qwen3.5-2B-Artemis-GGUF/resolve/main/assets/buttons/discord.png" width="83" alt="TurinTech on Discord"></a>
<a href="https://www.linkedin.com/company/turintechai"><img src="https://huggingface.co/turintech/Qwen3.5-2B-Artemis-GGUF/resolve/main/assets/buttons/turintech.png" width="98" alt="TurinTech on LinkedIn"></a>
</div>

| Download | GPU memory | Tool calls right, BFCL live |
| :---: | :---: | :---: |
| **1.395 GB** | **2.1 GiB** (original 4.3 GiB) | **184 of 258** (original 182) |

</div>
<!-- v2-header:end -->

## Run it

```bash
llama-server -hf turintech/Qwen3.5-2B-Artemis-GGUF:Q5_K_M --no-mmproj -np 1 --port 8080 -c 8192 --jinja
```

<!-- v2-apps:start -->
Ollama: `ollama run turintech/qwen3.5-2b-artemis` &nbsp;·&nbsp; LM Studio: [`turintech/qwen3.5-2b-artemis`](https://lmstudio.ai/turintech/qwen3.5-2b-artemis)
<!-- v2-apps:end -->

Needs llama.cpp with Qwen3.5 support and HTTPS for `-hf` (the Results table and the memory figures were measured with
b11617; the projector was converted and checked with b11889). Without `--no-mmproj`, `-hf` also downloads the
668 MB vision projector and loads it (images, below); `-np 1` keeps one slot. The 2.1 GiB of GPU
memory on this card was measured that way, text only with one slot. Every result below was measured with thinking off,
so send `"chat_template_kwargs": {"enable_thinking": false}` in the request, as in the example below.

<details>
<summary>Request example, images, settings and Ollama</summary>

Keep the `:Q5_K_M` tag: untagged llama.cpp downloads and Hugging Face's generated Ollama import select Q4_K_M instead.

The Results table uses greedy decoding with thinking off (the earlier GTX 1080 Ti run on the results page also sampled). The llama-server commands here and the Ollama packages set neither; send `chat_template_kwargs.enable_thinking` explicitly, as the request example does (with Ollama, `think: false`).

To run a downloaded file (`pip install -U huggingface_hub` for the `hf` command):

```bash
hf download turintech/Qwen3.5-2B-Artemis-GGUF Qwen3.5-2B-Artemis-Q5_K_M.gguf --local-dir .
llama-server -m Qwen3.5-2B-Artemis-Q5_K_M.gguf --port 8080 -c 8192 --jinja
```

`-c 8192` sets an 8,192-token context and `--jinja` uses the chat template stored in the file. In another terminal, wait for `curl -s http://localhost:8080/health` to return `{"status":"ok"}`, then send a tool request with thinking off:

```bash
curl http://localhost:8080/v1/chat/completions -H 'Content-Type: application/json' -d '{
  "messages": [{"role": "user", "content": "What is the weather in Paris right now, in celsius?"}],
  "tools": [{"type": "function", "function": {"name": "get_weather", "description": "Current weather for a city",
    "parameters": {"type": "object", "properties": {"city": {"type": "string"},
      "unit": {"type": "string", "enum": ["celsius", "fahrenheit"]}
    }, "required": ["city"]}
  }
  }],
  "chat_template_kwargs": {"enable_thinking": false}
}'
```

In our test run (Q5_K_M file, CPU, llama.cpp b11617) the reply's `tool_calls` held `get_weather` with `{"city":"Paris","unit":"celsius"}`. The tool-call response is in `choices[0].message.tool_calls`.

### Images

The vision projector is a separate file, converted from the original weights. `mmproj-F16.gguf` is the same
projector in F16.

```bash
hf download turintech/Qwen3.5-2B-Artemis-GGUF mmproj-BF16.gguf --local-dir .
llama-server -m Qwen3.5-2B-Artemis-Q5_K_M.gguf --mmproj mmproj-BF16.gguf --port 8080 -c 8192 --jinja
```

Send the image as a data URL in an `image_url` part of the user message. On 20 chart questions this file with the BF16
projector got 16 right (16 with the F16 one), against 14 for Unsloth's Q5_K_M with Unsloth's projector ([results page](RESULTS.md), Image questions).

### Ollama

Read-only registry checks on 16 October 2026 confirmed the tag aliases, model-layer SHA-256 hashes and package settings below against the files in this repository. This was not a fresh registry pull or inference test.

```bash
ollama run turintech/qwen3.5-2b-artemis:q5_k_m
```

`latest` selects `q5_k_m`. The explicit tags below use the same model bytes as the corresponding Hugging Face files.

| Tag | Hugging Face file | Size |
| --- | --- | --- |
| `q5_k_m` (default) | `Qwen3.5-2B-Artemis-Q5_K_M.gguf` | 1.395 GB |
| `q4_k_m` | `Qwen3.5-2B-Artemis-Q4_K_M.gguf` | **1.280 GB** |

GB is download size, not runtime memory. Packages use Ollama's Qwen3.5 renderer and tool parser, with temperature 1, top_k 20, top_p 0.95 and presence_penalty 1.5. The comparison benchmarks used llama.cpp with different sampling settings; these packages do not establish the same benchmark results in Ollama.

A separate Ollama 0.40.4 local-import smoke test covered our audited files with one tool prompt, greedy decoding, seed 20261015 and a 256-token output cap. In this test, omitting `think` enabled reasoning; `think:false` disabled it. This checks import and parser behavior on one prompt, not task accuracy or a fresh registry pull.

The packages hold the main file only. For images, use Ollama 0.40.11 or newer and pull from Hugging Face, which
brings the repository's projector along:

```bash
ollama run hf.co/turintech/Qwen3.5-2B-Artemis-GGUF:Q5_K_M
```

With Ollama 0.40.11 on 26 October, the same pull from Unsloth's repository of this model brought its projector
along and `ollama show` listed vision. A local package of our Q5_K_M file and `mmproj-F16.gguf` also listed vision,
answered 16 of the 20 chart questions and returned `get_weather` with Paris and celsius for the tool request
above. To build that package, put both files next to a Modelfile with two `FROM` lines:

```
FROM ./Qwen3.5-2B-Artemis-Q5_K_M.gguf
FROM ./mmproj-F16.gguf
RENDERER qwen3.5
PARSER qwen3.5
PARAMETER num_ctx 8192
```

</details>

<!-- v2-results:start -->
## Results

![Tool calls right on 258 BFCL live_simple tasks for our two files, the original and eight public files of the same model, with download sizes.](assets/comparison.png)

| File | Size | Tool calls (of 258) | GSM8K (of 250) | MMLU-Pro (of 280) | IFEval (of 539) |
| --- | --- | --- | --- | --- | --- |
| [**TurinTech Q5_K_M**](https://huggingface.co/turintech/Qwen3.5-2B-Artemis-GGUF/resolve/main/Qwen3.5-2B-Artemis-Q5_K_M.gguf) | 1.395 GB | 184 | 190 | 69 | **374** |
| [**TurinTech Q4_K_M**](https://huggingface.co/turintech/Qwen3.5-2B-Artemis-GGUF/resolve/main/Qwen3.5-2B-Artemis-Q4_K_M.gguf) | 1.280 GB | **189** | 185 | 67 | 347 |
| bartowski Q4_K_M | 1.396 GB | 177 | **192** | 59 | 358 |
| Unsloth UD-Q4_K_XL | 1.340 GB | 170 | 173 | 62 | 363 |
| Unsloth Q5_K_S | 1.385 GB | 179 | 182 | **73** | 346 |
| Unsloth Q4_K_M | 1.281 GB | 163 | 185 | 59 | 354 |
| BF16 original | 3.776 GB | 182 | 189 | 69 | 359 |

The records of how the files were chosen do not mention these item sets; they also do not name the problems of the GSM8K and MMLU-Pro samples measured before the choice, so an overlap with those cannot be ruled out ([How it was tested](#how-it-was-tested)). Bold marks the best in each column. After correcting for 24 comparisons named before the run, our Q4_K_M is ahead of Unsloth's Q4_K_M of the same size on tool calls (189 against 163; Unsloth's file made no tool call 37 times, ours 12, and every task expects a call). No corrected test separated the default Q5_K_M from the original, bartowski's Q4_K_M or Unsloth's UD-Q4_K_XL. On IFEval the Q5_K_M followed 374 prompts against 346 for Unsloth's Q5_K_S; that test passes the correction on the 539 prompts counted here (p 0.042) and not on all 541, as the comparisons were first named (0.067), so the card does not claim it. MMLU-Pro allowed 8 output tokens for the answer letter; a reply with no letter counts as wrong, 43 times for our Q5_K_M and 54 for the original. [Full results, memory and method](RESULTS.md).
<!-- v2-results:end -->

<!-- v2-files:start -->
## Files

| File | Size | Peak GPU memory | Use it for |
| --- | --- | --- | --- |
| [`Qwen3.5-2B-Artemis-Q5_K_M.gguf`](https://huggingface.co/turintech/Qwen3.5-2B-Artemis-GGUF/resolve/main/Qwen3.5-2B-Artemis-Q5_K_M.gguf) | 1.39 GB | 2.1 GiB | Default, Ollama tag `q5_k_m` (latest) |
| [`Qwen3.5-2B-Artemis-Q4_K_M.gguf`](https://huggingface.co/turintech/Qwen3.5-2B-Artemis-GGUF/resolve/main/Qwen3.5-2B-Artemis-Q4_K_M.gguf) | 1.28 GB | 2.0 GiB | Smaller download, Ollama tag `q4_k_m` |
| [`Qwen3.5-2B-Artemis-imatrix.gguf`](https://huggingface.co/turintech/Qwen3.5-2B-Artemis-GGUF/resolve/main/Qwen3.5-2B-Artemis-imatrix.gguf) | 4 MB |  | Importance matrix, for reference |
| [`mmproj-BF16.gguf`](https://huggingface.co/turintech/Qwen3.5-2B-Artemis-GGUF/resolve/main/mmproj-BF16.gguf) | 671 MB |  | Image input, with `--mmproj` |
| [`mmproj-F16.gguf`](https://huggingface.co/turintech/Qwen3.5-2B-Artemis-GGUF/resolve/main/mmproj-F16.gguf) | 668 MB |  | Image input, with `--mmproj` |

The vision projector is optional; `-hf` downloads `mmproj-F16.gguf` unless `--no-mmproj` is given. Peak GPU memory measured on NVIDIA RTX 5090 (AMD EPYC 7V13 host), llama.cpp b11617, all layers on the GPU, 8,192-token context, one slot (-np 1), prompt cache off (--cache-ram 0), first 25 items of each task, without the projector; the host RAM figure is the peak over the full task suite with llama-server's default 8 GiB prompt cache. CPU only: AMD Ryzen 9 5900X, 12 threads, llama.cpp b11617 CPU build (g++ 9.4.0), -c 8192 --jinja --cache-ram 0 with llama-server's default slots, peak resident memory over three 200-token chat completions, the memory-mapped file included. Without a tag, `-hf` and `hf.co` fetch `Qwen3.5-2B-Artemis-Q4_K_M.gguf`, not the default file, so always add the tag.
<!-- v2-files:end -->

<!-- v2-pick:start -->
## Pick this model

- **Good for** tool calls, maths and instruction following with thinking off on a small GPU, in a 1.395 GB download that peaked at 2.1 GiB of GPU memory with the Run it command's settings; image input through the projector was checked on 20 chart questions.
- **Pick another file** when the smallest download matters: our Q4_K_M (1.280 GB) got the most tool calls right, 189 of 258, and followed 347 of 539 IFEval prompts against 374 for the Q5_K_M; the planned tests did not compare our two files. For code, an earlier HumanEval+ check passed 73 of 164 tasks for the Q5_K_M against 81 for the original and 85 for Unsloth's UD-Q4_K_XL. Unsloth's Q8_0 (2.012 GB) got the most GSM8K problems right, 200 of 250 against 190, a comparison outside the planned tests, and is closest to the original (KL .0010 against .0073 on WikiText-2).
<!-- v2-pick:end -->

## How it was made

Made by TurinTech from a BF16 conversion of [Qwen/Qwen3.5-2B](https://huggingface.co/Qwen/Qwen3.5-2B) without the
multi-token prediction (MTP) layer. Each file is a per-tensor mix of standard llama.cpp quant types, quantized with an
importance matrix computed from human-written text (OpenAssistant chat, WikiText and Python functions), so its label is a size class; the tensor types, the naming rule
and the calibration sources are on the [results page](RESULTS.md). Stock llama.cpp, Ollama and LM Studio run the files.
The vision encoder is a separate projector file, converted from the original weights.

## How it was tested

Every file in the Results table ran on one NVIDIA RTX 5090 with llama.cpp b11617, Qwen's original chat template,
greedy decoding, thinking off and one slot. The files were chosen on closeness to the original over two texts
(WikiText-2 and OpenAssistant chat), with BFCL simple tool calls, GSM8K problems and an MMLU-Pro sample measured before
the choice. The Results table uses other item sets, which the records of that choice do not mention: GSM8K test problems
1069 to 1318, a new MMLU-Pro sample, BFCL live_simple (60 of its 258 tasks ran in a check after the files were chosen)
and IFEval. The records do not name the problems of the earlier GSM8K sample or the questions of the earlier MMLU-Pro sample, so an overlap with the new sets cannot be ruled out.
IFEval is scored on 539 of its 541 prompts because two ask for a count of a punctuation mark that the upstream checker
scores at random. The [results page](RESULTS.md) has the method, the full tables with the tasks the files were chosen
on, memory on a GPU and on a CPU alone, the image check and the earlier runs on other machines.

<!-- closeness:start -->
## Closeness to the original

The closeness numbers from the tables on the [results page](RESULTS.md), in one fixed layout with the protocol behind each table.

<details>
<summary>Protocols and standard tables</summary>

- Mean KLD: the mean KL divergence between the reference's and the file's next-token distributions, computed and averaged as each protocol's Tool line says. Lower is closer.
- 99th-percentile KLD: the 99th percentile of the per-token values. Lower is closer.
- Same top p: llama.cpp's name for top-1 agreement, the share of scored tokens where the file and the reference pick the same most likely token. Higher is closer.
- PPL and PPL ratio: the file's perplexity on the text, and that perplexity divided by the reference's (1 means the same). They measure prediction of the text, not closeness.

n/a means the card's tables or our run records do not have that value.

### Protocol `rtx5090-2026-10-23`

One NVIDIA RTX 5090, October 2026.

- Reference: BF16 GGUF conversion of Qwen/Qwen3.5-2B revision 15852e8c16360a2fea060d615a32b45270f8a8fc, without the MTP layer, made with llama.cpp b11617 (3,775,709,152 bytes, SHA-256 9ded50dbc63830b303fe20684f3f97c7ba7bc2aa85eaef61a015e8b5d94444bd)
- Text `wiki`: WikiText-2 test; dataset: Salesforce/wikitext at `b08601e04326c79dfdd32d625aee71d232d685c3`; config: wikitext-2-raw-v1; split: test; chunks: 60; context (tokens): 512; text SHA-256: bbf94c53a05abe9ee670d3b6343608095822c85e26de37c70b24fc571964574a
- Text `chat`: OpenAssistant validation conversations (English threads as User/Assistant text); dataset: OpenAssistant/oasst1 at `fdf72ae0827c1cda404aff25b6603abec9e3399b`; split: validation; chunks: 60; context (tokens): 512; text SHA-256: 0a3499a7eaead8f4a40655a868e7faee1ee664e258d09a77cd8f3d97216fc8b7
- Tool: `llama-perplexity --kl-divergence` against the reference's saved log-probabilities, chunks of 512 tokens; Mean KLD, 99th-percentile KLD (llama.cpp's 99.0% KLD), Same top p and PPL ratio (Mean PPL(Q)/PPL(base)) are llama.cpp's own summary lines
- llama.cpp build: b11617 (commit 14310190cd0a0c831fe949ac8cbedd8abdc90695)
- Command: `llama-perplexity -m <file.gguf> -f <text> --kl-divergence-base <reference-text.kld> --kl-divergence -c 512 --chunks 60 -t 16 -ngl 99`; the reference logs were written with the same command without `--kl-divergence`. Taken from the committed scoring script with the chunks, threads and GPU layers recorded for each run
- Hardware: one NVIDIA RTX 5090 (AMD EPYC 7V13 host)
- Settings: 16 threads, all layers on the GPU; the KL command sets no flash attention or KV cache flags, so llama-perplexity's defaults applied (the flash attention and F16 KV settings on the card are for the task runs)
- KL unit: nats (natural log)
- Measured by: TurinTech downloaded the Unsloth and bartowski files at the revisions below, checked each by SHA-256 and measured every file in this table with the same reference, binary and machine
- Selection: the candidate files were tuned on KL over these same two texts, so these columns are not independent tests
- Source, on the results page: the table columns "KL chat", "Same next token, chat", "KL wiki", "Same next token, wiki"
- Comparison files: Unsloth: `unsloth/Qwen3.5-2B-GGUF` at `f6d5376be1ed`, `Qwen3.5-2B-Q4_K_M.gguf`, SHA-256 aaf42c8b7c3cab2bf3d69c355048d4a0ee9973d48f16c731c0520ee914699223; Unsloth: `unsloth/Qwen3.5-2B-GGUF` at `f6d5376be1ed`, `Qwen3.5-2B-UD-Q4_K_XL.gguf`, SHA-256 0af96165ea615bea39a04118d63f0b6d35908aea850ee4a51aa6151d851b8b35; Unsloth: `unsloth/Qwen3.5-2B-GGUF` at `f6d5376be1ed`, `Qwen3.5-2B-Q5_K_S.gguf`, SHA-256 5503c57f038bd201e0583d64d50d4aebba2f628004834cb4d32abb141eb1bfda; Unsloth: `unsloth/Qwen3.5-2B-GGUF` at `f6d5376be1ed`, `Qwen3.5-2B-Q5_K_M.gguf`, SHA-256 1885b3a9195f8cc09da9a7a7a75afdc1e8d5cbf9fc4a499c3961dddea37098ac; Unsloth: `unsloth/Qwen3.5-2B-GGUF` at `f6d5376be1ed`, `Qwen3.5-2B-Q8_0.gguf`, SHA-256 1b04acba824817554f4ce23639bc8495ff70453b8fcb047900c731521021f2c1; bartowski: `bartowski/Qwen_Qwen3.5-2B-GGUF` at `7d26695454df`, `Qwen_Qwen3.5-2B-Q4_K_S.gguf`, SHA-256 55b574899b75180d084238ffbf5d3d165c568a3d73e1edbd3c826682a986c8d4; bartowski: `bartowski/Qwen_Qwen3.5-2B-GGUF` at `7d26695454df`, `Qwen_Qwen3.5-2B-Q4_K_M.gguf`, SHA-256 57a1085840f497d764a7fc5d346922dbde961efb54cc792ea81d694fd846a1d8; bartowski: `bartowski/Qwen_Qwen3.5-2B-GGUF` at `7d26695454df`, `Qwen_Qwen3.5-2B-Q5_K_M.gguf`, SHA-256 3f50d5f830873c22d33558f69eb2c34aa59858f37e7a58a982aae88bb38ebe88

Protocol `rtx5090-2026-10-23`, text `wiki` (WikiText-2 test):

| File | Repository | Measured by | Size (GB) | Size (bytes) | Mean KLD (nats) | Same top p (top-1 agreement, %) |
| --- | --- | --- | --- | --- | --- | --- |
| BF16 GGUF of Qwen/Qwen3.5-2B without MTP | `Qwen/Qwen3.5-2B` at `15852e8c1636` | reference | 3.776 | 3775709152 | reference | reference |
| `Qwen3.5-2B-Artemis-Q5_K_M.gguf` | `turintech/Qwen3.5-2B-Artemis-GGUF` at `2581fde8d1f4` | TurinTech | 1.395 | 1394786208 | 0.0073 | 95.0 |
| `Qwen3.5-2B-Artemis-Q4_K_M.gguf` | `turintech/Qwen3.5-2B-Artemis-GGUF` at `2581fde8d1f4` | TurinTech | 1.280 | 1279573920 | 0.0125 | 93.8 |
| `Qwen3.5-2B-Q4_K_M.gguf` | `unsloth/Qwen3.5-2B-GGUF` at `f6d5376be1ed` | TurinTech | 1.281 | 1280835840 | 0.0242 | 92.2 |
| `Qwen3.5-2B-UD-Q4_K_XL.gguf` | `unsloth/Qwen3.5-2B-GGUF` at `f6d5376be1ed` | TurinTech | 1.340 | 1339752704 | 0.0173 | 93.1 |
| `Qwen3.5-2B-Q5_K_S.gguf` | `unsloth/Qwen3.5-2B-GGUF` at `f6d5376be1ed` | TurinTech | 1.385 | 1384546560 | 0.0102 | 94.3 |
| `Qwen3.5-2B-Q5_K_M.gguf` | `unsloth/Qwen3.5-2B-GGUF` at `f6d5376be1ed` | TurinTech | 1.435 | 1435238656 | 0.0083 | 94.9 |
| `Qwen3.5-2B-Q8_0.gguf` | `unsloth/Qwen3.5-2B-GGUF` at `f6d5376be1ed` | TurinTech | 2.012 | 2012012800 | 0.0010 | 98.3 |
| `Qwen_Qwen3.5-2B-Q4_K_S.gguf` | `bartowski/Qwen_Qwen3.5-2B-GGUF` at `7d26695454df` | TurinTech | 1.328 | 1327696992 | 0.0267 | 91.5 |
| `Qwen_Qwen3.5-2B-Q4_K_M.gguf` | `bartowski/Qwen_Qwen3.5-2B-GGUF` at `7d26695454df` | TurinTech | 1.396 | 1396198496 | 0.0209 | 92.5 |
| `Qwen_Qwen3.5-2B-Q5_K_M.gguf` | `bartowski/Qwen_Qwen3.5-2B-GGUF` at `7d26695454df` | TurinTech | 1.568 | 1568476256 | 0.0073 | 95.3 |

Protocol `rtx5090-2026-10-23`, text `chat` (OpenAssistant validation conversations (English threads as User/Assistant text)):

| File | Repository | Measured by | Size (GB) | Size (bytes) | Mean KLD (nats) | Same top p (top-1 agreement, %) |
| --- | --- | --- | --- | --- | --- | --- |
| BF16 GGUF of Qwen/Qwen3.5-2B without MTP | `Qwen/Qwen3.5-2B` at `15852e8c1636` | reference | 3.776 | 3775709152 | reference | reference |
| `Qwen3.5-2B-Artemis-Q5_K_M.gguf` | `turintech/Qwen3.5-2B-Artemis-GGUF` at `2581fde8d1f4` | TurinTech | 1.395 | 1394786208 | 0.0068 | 95.8 |
| `Qwen3.5-2B-Artemis-Q4_K_M.gguf` | `turintech/Qwen3.5-2B-Artemis-GGUF` at `2581fde8d1f4` | TurinTech | 1.280 | 1279573920 | 0.0121 | 94.6 |
| `Qwen3.5-2B-Q4_K_M.gguf` | `unsloth/Qwen3.5-2B-GGUF` at `f6d5376be1ed` | TurinTech | 1.281 | 1280835840 | 0.0202 | 93.2 |
| `Qwen3.5-2B-UD-Q4_K_XL.gguf` | `unsloth/Qwen3.5-2B-GGUF` at `f6d5376be1ed` | TurinTech | 1.340 | 1339752704 | 0.0150 | 94.2 |
| `Qwen3.5-2B-Q5_K_S.gguf` | `unsloth/Qwen3.5-2B-GGUF` at `f6d5376be1ed` | TurinTech | 1.385 | 1384546560 | 0.0088 | 95.3 |
| `Qwen3.5-2B-Q5_K_M.gguf` | `unsloth/Qwen3.5-2B-GGUF` at `f6d5376be1ed` | TurinTech | 1.435 | 1435238656 | 0.0071 | 95.8 |
| `Qwen3.5-2B-Q8_0.gguf` | `unsloth/Qwen3.5-2B-GGUF` at `f6d5376be1ed` | TurinTech | 2.012 | 2012012800 | 0.0009 | 98.7 |
| `Qwen_Qwen3.5-2B-Q4_K_S.gguf` | `bartowski/Qwen_Qwen3.5-2B-GGUF` at `7d26695454df` | TurinTech | 1.328 | 1327696992 | 0.0231 | 92.7 |
| `Qwen_Qwen3.5-2B-Q4_K_M.gguf` | `bartowski/Qwen_Qwen3.5-2B-GGUF` at `7d26695454df` | TurinTech | 1.396 | 1396198496 | 0.0183 | 93.4 |
| `Qwen_Qwen3.5-2B-Q5_K_M.gguf` | `bartowski/Qwen_Qwen3.5-2B-GGUF` at `7d26695454df` | TurinTech | 1.568 | 1568476256 | 0.0065 | 96.0 |

### Protocol `gtx1080ti-2026-10-15`

NVIDIA GTX 1080 Ti, 15 October 2026.

- Reference: BF16 GGUF conversion of Qwen/Qwen3.5-2B revision 15852e8c16360a2fea060d615a32b45270f8a8fc, without the MTP layer (3.776 GB)
- Text `c4`: C4 validation, held-out half; split: validation; chunks: 40; context (tokens): 1024
- Text `opus`: OPUS-100 test, held-out half; split: test; chunks: 30; context (tokens): 1024
- llama.cpp build: b11540 (commit 1e6f04a)
- Hardware: NVIDIA GTX 1080 Ti
- Measured by: TurinTech measured every file in this table on the same machine; our two files were measured as pre-release builds that differ from the published files only in header metadata (128 bytes), with the same tensor data
- Selection: held-out halves of the C4 and OPUS-100 data, run at the end after the files had been built and chosen on the tuning halves
- Source, on the results page: the table column "KL C4 / OPUS"
- Notes: a separate GB10 re-check on the card prints only relative changes in mean KL, so it has no table here
- Comparison files: bartowski: `bartowski/Qwen_Qwen3.5-2B-GGUF` at `7d26695454df`, `Qwen_Qwen3.5-2B-Q4_K_M.gguf`, SHA-256 57a1085840f497d764a7fc5d346922dbde961efb54cc792ea81d694fd846a1d8; Unsloth: `unsloth/Qwen3.5-2B-GGUF` at `f6d5376be1ed`, `Qwen3.5-2B-UD-Q4_K_XL.gguf`, SHA-256 0af96165ea615bea39a04118d63f0b6d35908aea850ee4a51aa6151d851b8b35; bartowski: `bartowski/Qwen_Qwen3.5-2B-GGUF` at `7d26695454df`, `Qwen_Qwen3.5-2B-Q4_K_S.gguf`, SHA-256 55b574899b75180d084238ffbf5d3d165c568a3d73e1edbd3c826682a986c8d4; Unsloth: `unsloth/Qwen3.5-2B-GGUF` at `f6d5376be1ed`, `Qwen3.5-2B-Q4_K_M.gguf`, SHA-256 aaf42c8b7c3cab2bf3d69c355048d4a0ee9973d48f16c731c0520ee914699223

Protocol `gtx1080ti-2026-10-15`, text `c4` (C4 validation, held-out half):

| File | Repository | Measured by | Size (GB) | Size (bytes) | Mean KLD |
| --- | --- | --- | --- | --- | --- |
| BF16 GGUF of Qwen/Qwen3.5-2B without MTP | `Qwen/Qwen3.5-2B` at `15852e8c1636` | reference | 3.776 | n/a | reference |
| `Qwen3.5-2B-Artemis-Q5_K_M.gguf` | `turintech/Qwen3.5-2B-Artemis-GGUF` | TurinTech | 1.395 | 1394786208 | 0.0070 |
| `Qwen_Qwen3.5-2B-Q4_K_M.gguf` | `bartowski/Qwen_Qwen3.5-2B-GGUF` at `7d26695454df` | TurinTech | 1.396 | 1396198496 | 0.0184 |
| `Qwen3.5-2B-UD-Q4_K_XL.gguf` | `unsloth/Qwen3.5-2B-GGUF` at `f6d5376be1ed` | TurinTech | 1.340 | 1339752704 | 0.0161 |
| `Qwen_Qwen3.5-2B-Q4_K_S.gguf` | `bartowski/Qwen_Qwen3.5-2B-GGUF` at `7d26695454df` | TurinTech | 1.328 | 1327696992 | 0.0240 |
| `Qwen3.5-2B-Artemis-Q4_K_M.gguf` | `turintech/Qwen3.5-2B-Artemis-GGUF` | TurinTech | 1.280 | 1279573920 | 0.0119 |
| `Qwen3.5-2B-Q4_K_M.gguf` | `unsloth/Qwen3.5-2B-GGUF` at `f6d5376be1ed` | TurinTech | 1.281 | 1280835840 | 0.0218 |

Protocol `gtx1080ti-2026-10-15`, text `opus` (OPUS-100 test, held-out half):

| File | Repository | Measured by | Size (GB) | Size (bytes) | Mean KLD |
| --- | --- | --- | --- | --- | --- |
| BF16 GGUF of Qwen/Qwen3.5-2B without MTP | `Qwen/Qwen3.5-2B` at `15852e8c1636` | reference | 3.776 | n/a | reference |
| `Qwen3.5-2B-Artemis-Q5_K_M.gguf` | `turintech/Qwen3.5-2B-Artemis-GGUF` | TurinTech | 1.395 | 1394786208 | 0.0080 |
| `Qwen_Qwen3.5-2B-Q4_K_M.gguf` | `bartowski/Qwen_Qwen3.5-2B-GGUF` at `7d26695454df` | TurinTech | 1.396 | 1396198496 | 0.0229 |
| `Qwen3.5-2B-UD-Q4_K_XL.gguf` | `unsloth/Qwen3.5-2B-GGUF` at `f6d5376be1ed` | TurinTech | 1.340 | 1339752704 | 0.0185 |
| `Qwen_Qwen3.5-2B-Q4_K_S.gguf` | `bartowski/Qwen_Qwen3.5-2B-GGUF` at `7d26695454df` | TurinTech | 1.328 | 1327696992 | 0.0300 |
| `Qwen3.5-2B-Artemis-Q4_K_M.gguf` | `turintech/Qwen3.5-2B-Artemis-GGUF` | TurinTech | 1.280 | 1279573920 | 0.0137 |
| `Qwen3.5-2B-Q4_K_M.gguf` | `unsloth/Qwen3.5-2B-GGUF` at `f6d5376be1ed` | TurinTech | 1.281 | 1280835840 | 0.0253 |

### Protocol `cpu-probe-2026-10-15`

Fresh probe, 15 October 2026 (workstation CPU, CPU only, 8 threads).

- Reference: Unsloth's public BF16 GGUF of Qwen/Qwen3.5-2B, `unsloth/Qwen3.5-2B-GGUF` at `f6d5376be1edb4d416d56da11e5397a961aca8ae`, file `Qwen3.5-2B-BF16.gguf` (3,775,709,216 bytes, SHA-256 dc11be2ca4519954a3e4b013ef59497b5522209987d67891851113eda89619f1)
- Text `probe6`: Six fixed documents: two recent Wikipedia extracts, two authored code files and two authored chats; chunks: 2 per document; context (tokens): 256; text SHA-256: prose-literature 328e88173fa5ef54cdd72c74ded2968182b4d1e79e89f7dc5ef991c2311740f2; prose-space 872a3d009605ccf22deed05eb9d8eb378d6aad129cd1d26c609f983bdf2a3a53; code-panel 8a86fcd63e889dfffa87a6b5edfe7525f54ea2c2063bb653992e6299e1becd8e; code-runner 41c5af961875d9b5c3e91b82aa3e89c5808408c39293259ee4b402eda07585e1; chat-debug e490eafde70ac0aa94c71bb4b28bc3efaa344d33b4e68becafaf9f022e2eb724; chat-travel 80fbaecbad00bee59eaa569a21d12deea7d6db4635b3e1e887a2e0633ae5102e
- Tool: `llama-perplexity --kl-divergence` on each of six documents, two chunks of 256 tokens each, against the reference's saved log-probabilities; the value is the plain mean of the six documents' Mean KLD values
- llama.cpp build: b11617 (commit 14310190cd0a0c831fe949ac8cbedd8abdc90695)
- Command: `llama-perplexity -m <file.gguf> --kl-divergence-base <reference-document.kld> --kl-divergence -c 256 --chunks 2 -ngl 0 -t 8` for each document; the reference logs were written with `llama-perplexity -m <BF16.gguf> -f <document> --save-all-logits <reference-document.kld> -c 256 --chunks 2 -ngl 0 -t 8`
- Hardware: workstation CPU, CPU only, 8 threads
- Settings: llama-perplexity defaults otherwise; no flash attention flag
- KL unit: nats (natural log)
- Measured by: TurinTech downloaded the Unsloth and bartowski files at the revisions below, checked each by SHA-256 and measured every file in this table with the same reference, binary and machine
- Selection: the six documents were frozen before the comparisons and were not used for calibration or for choosing files
- Source, on the results page: the table column "Mean KL ours / public"
- Comparison files: Unsloth: `unsloth/Qwen3.5-2B-GGUF` at `f6d5376be1ed`, `Qwen3.5-2B-Q4_K_M.gguf`, SHA-256 aaf42c8b7c3cab2bf3d69c355048d4a0ee9973d48f16c731c0520ee914699223; bartowski: `bartowski/Qwen_Qwen3.5-2B-GGUF` at `7d26695454df`, `Qwen_Qwen3.5-2B-Q4_K_M.gguf`, SHA-256 57a1085840f497d764a7fc5d346922dbde961efb54cc792ea81d694fd846a1d8; Unsloth: `unsloth/Qwen3.5-2B-GGUF` at `f6d5376be1ed`, `Qwen3.5-2B-UD-Q4_K_XL.gguf`, SHA-256 0af96165ea615bea39a04118d63f0b6d35908aea850ee4a51aa6151d851b8b35; Unsloth: `unsloth/Qwen3.5-2B-GGUF` at `f6d5376be1ed`, `Qwen3.5-2B-Q5_K_S.gguf`, SHA-256 5503c57f038bd201e0583d64d50d4aebba2f628004834cb4d32abb141eb1bfda

Protocol `cpu-probe-2026-10-15`, text `probe6` (Six fixed documents: two recent Wikipedia extracts, two authored code files and two authored chats):

| File | Repository | Measured by | Size (GB) | Size (bytes) | Mean KLD (nats) |
| --- | --- | --- | --- | --- | --- |
| `Qwen3.5-2B-BF16.gguf` | `unsloth/Qwen3.5-2B-GGUF` at `f6d5376be1ed` | reference | n/a | 3775709216 | reference |
| `Qwen3.5-2B-Artemis-Q4_K_M.gguf` | `turintech/Qwen3.5-2B-Artemis-GGUF` at `54b7cf58be84` | TurinTech | 1.280 | 1279573920 | 0.016292 |
| `Qwen3.5-2B-Artemis-Q5_K_M.gguf` | `turintech/Qwen3.5-2B-Artemis-GGUF` at `54b7cf58be84` | TurinTech | 1.395 | 1394786208 | 0.010963 |
| `Qwen3.5-2B-Q4_K_M.gguf` | `unsloth/Qwen3.5-2B-GGUF` at `f6d5376be1ed` | TurinTech | 1.281 | 1280835840 | 0.028885 |
| `Qwen_Qwen3.5-2B-Q4_K_M.gguf` | `bartowski/Qwen_Qwen3.5-2B-GGUF` at `7d26695454df` | TurinTech | 1.396 | 1396198496 | 0.025387 |
| `Qwen3.5-2B-UD-Q4_K_XL.gguf` | `unsloth/Qwen3.5-2B-GGUF` at `f6d5376be1ed` | TurinTech | 1.340 | 1339752704 | 0.019526 |
| `Qwen3.5-2B-Q5_K_S.gguf` | `unsloth/Qwen3.5-2B-GGUF` at `f6d5376be1ed` | TurinTech | 1.385 | 1384546560 | 0.012118 |

</details>
<!-- closeness:end -->

<!-- v2-checksums:start -->
<details>
<summary>File checksums</summary>

| File | Bytes | sha256 |
| --- | --- | --- |
| `Qwen3.5-2B-Artemis-Q5_K_M.gguf` | 1,394,786,208 | `00643c030243fd097ea7e3b3877f06c740562b4ed066964b2cd6d13c23c9820d` |
| `Qwen3.5-2B-Artemis-Q4_K_M.gguf` | 1,279,573,920 | `86134884b896fdf3072c75a1028aa68361463e133be34b59453bcf4841205636` |
| `Qwen3.5-2B-Artemis-imatrix.gguf` (importance matrix, not a model) | 3,913,792 | `1800fbf6f3a53c4f337de051bd915b0b82cb6518caa376a8ab9f3a8e3e98043f` |
| `mmproj-BF16.gguf` | 671,372,704 | `2c080ac1e2f47032f4eaa765ffe4612ed0eab8329174a76110e2696fb3e15e63` |
| `mmproj-F16.gguf` | 668,226,976 | `ecbea1bda7d4bedb3851cf47f440ba5f8207a5943c6336aa482994825cf0d16f` |

</details>
<!-- v2-checksums:end -->

<!-- v2-footer:start -->
---

<div align="center">

[Artemis](https://www.turintech.ai/product/overview) is TurinTech's optimisation platform: teams use it to make their own models smaller and faster, or to optimise their code.

[All our models](https://www.turintech.ai/models) · [LinkedIn](https://www.linkedin.com/company/turintechai) · [Questions and requests](https://huggingface.co/spaces/turintech/README/discussions/1)

<sub>Apache-2.0, as released by Qwen (Alibaba Cloud) ([licence](https://huggingface.co/Qwen/Qwen3.5-2B/blob/main/LICENSE)); see `LICENSE` and `NOTICE`. An independent TurinTech release, not affiliated with or endorsed by Qwen (Alibaba Cloud). When serving these files to others, for example through an API, an inference provider or OpenRouter, we'd appreciate a mention of TurinTech (turintech.ai) as the source of the quantization.</sub>

These files keep improving.

</div>
<!-- v2-footer:end -->
