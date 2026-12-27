---
license: apache-2.0
license_link: https://ai.google.dev/gemma/docs/gemma_4_license
base_model: google/gemma-4-E2B-it-qat-q4_0-unquantized
base_model_relation: quantized
library_name: gguf
pipeline_tag: image-text-to-text
tags:
- turintech
- artemis
- gemma
- gguf
- llama.cpp
- quantized
- vision
- mtp
model-index:
- name: gemma-4-E2B-it-Artemis-GGUF
  results:
  - task:
      type: text-generation
      name: Text generation
    dataset:
      type: gorilla-llm/Berkeley-Function-Calling-Leaderboard
      name: BFCL live
    metrics:
    - type: tool_calls_right
      value: 196
      name: Tool calls (of 258)
    source:
      name: TurinTech
      url: https://huggingface.co/turintech/gemma-4-E2B-it-Artemis-GGUF#results
  - task:
      type: text-generation
      name: Text generation
    dataset:
      type: openai/gsm8k
      name: GSM8K, last 250
    metrics:
    - type: gsm8k_right
      value: 221
      name: Correct (of 250)
    source:
      name: TurinTech
      url: https://huggingface.co/turintech/gemma-4-E2B-it-Artemis-GGUF#results
  - task:
      type: text-generation
      name: Text generation
    dataset:
      type: TIGER-Lab/MMLU-Pro
      name: MMLU-Pro sample
    metrics:
    - type: mmlu_pro_right
      value: 57
      name: Correct (of 280)
    source:
      name: TurinTech
      url: https://huggingface.co/turintech/gemma-4-E2B-it-Artemis-GGUF#results
  - task:
      type: text-generation
      name: Text generation
    dataset:
      type: google/IFEval
      name: IFEval
    metrics:
    - type: ifeval_followed
      value: 410
      name: Followed (of 539)
    source:
      name: TurinTech
      url: https://huggingface.co/turintech/gemma-4-E2B-it-Artemis-GGUF#results
---

<!-- v2-header:start -->
<div align="center">

<a href="https://www.turintech.ai"><img src="https://huggingface.co/turintech/gemma-4-E2B-it-Artemis-GGUF/resolve/main/assets/turintech-logo-v2.png" width="360" alt="TurinTech"></a>

<em>TurinTech models, built with Artemis</em>

<h3 align="center" style="justify-content: center;">Google's Gemma 4 E2B for chat and tool calls on a CPU, compressed with Artemis from the QAT checkpoint</h3>

<div style="display: flex; flex-wrap: wrap; justify-content: center; align-items: center; gap: 6px;">
<a href="https://www.turintech.ai"><img src="https://huggingface.co/turintech/gemma-4-E2B-it-Artemis-GGUF/resolve/main/assets/buttons/artemis.png" width="84" alt="Artemis"></a>
<a href="https://huggingface.co/turintech"><img src="https://huggingface.co/turintech/gemma-4-E2B-it-Artemis-GGUF/resolve/main/assets/buttons/other-models.png" width="122" alt="Other TurinTech models on Hugging Face"></a>
<a href="https://ollama.com/turintech/gemma-4-e2b-it-artemis"><img src="https://huggingface.co/turintech/gemma-4-E2B-it-Artemis-GGUF/resolve/main/assets/buttons/ollama.png" width="78" alt="Run it with Ollama"></a>
<a href="https://lmstudio.ai/turintech/gemma-4-e2b-it-artemis"><img src="https://huggingface.co/turintech/gemma-4-E2B-it-Artemis-GGUF/resolve/main/assets/buttons/lm-studio.png" width="99" alt="Run it in LM Studio"></a>
<a href="https://discord.gg/5mCDSyU9sT"><img src="https://huggingface.co/turintech/gemma-4-E2B-it-Artemis-GGUF/resolve/main/assets/buttons/discord.png" width="83" alt="TurinTech on Discord"></a>
<a href="https://www.linkedin.com/company/turintechai"><img src="https://huggingface.co/turintech/gemma-4-E2B-it-Artemis-GGUF/resolve/main/assets/buttons/turintech.png" width="98" alt="TurinTech on LinkedIn"></a>
</div>

| Download | CPU memory | Tool calls right, BFCL live |
| :---: | :---: | :---: |
| **2.31 GB** | **3.6 GiB** (original 4.7 GiB) | **196 of 258** (original 194) |

</div>
<!-- v2-header:end -->

## Run it

```bash
llama-server -hf turintech/gemma-4-E2B-it-Artemis-GGUF:Q3_K_L --no-mmproj -np 1 --cache-ram 0 --port 8080 -c 8192 --jinja
```

<!-- v2-apps:start -->
Ollama: `ollama run turintech/gemma-4-e2b-it-artemis` &nbsp;·&nbsp; LM Studio: [`turintech/gemma-4-e2b-it-artemis`](https://lmstudio.ai/turintech/gemma-4-e2b-it-artemis)
<!-- v2-apps:end -->

Needs llama.cpp with Gemma 4 support (the Results table and the memory figures were measured with b11617; the projector
and the MTP drafter were converted, checked and measured with b11889). Without `--no-mmproj`, `-hf` also downloads the
986 MB vision projector and loads it (images, below). `-np 1` keeps one slot and `--cache-ram 0` turns off
llama-server's prompt cache in RAM (8 GiB by default): the 3.6 GiB of CPU memory on this card was measured that way,
text only, and with the default cache memory grew to 11.8 GiB over the full task suite. The chat template turns thinking
on by default: the server returns it in `message.reasoning_content` and the answer in `message.content`, so allow enough
output tokens (about 1,500), or send `"chat_template_kwargs": {"enable_thinking": false}` to turn it off, which is how
every result below was measured.

<details>
<summary>Request example, images, the MTP drafter, Ollama and a local download</summary>

```bash
curl http://localhost:8080/v1/chat/completions -H 'Content-Type: application/json' -d '{
  "messages": [{"role": "user", "content": "In two sentences, why is the sky blue?"}],
  "max_tokens": 1500
}'
```

`-c 8192` sets an 8,192-token context and `--jinja` uses the chat template stored in the file. Leave the server running
and send the request from a second terminal. Tool calls use the same endpoint with a `tools` list and come back in
`choices[0].message.tool_calls`. To run a downloaded file (`pip install -U huggingface_hub` for the `hf` command):

```bash
hf download turintech/gemma-4-E2B-it-Artemis-GGUF gemma-4-E2B-it-Artemis-Q3_K_L.gguf --local-dir .
llama-server -m gemma-4-E2B-it-Artemis-Q3_K_L.gguf -np 1 --cache-ram 0 --port 8080 -c 8192 --jinja
```

The same command runs the other three files; `-m` loads no projector. On an Apple M3 Max (36 GB) with llama.cpp Metal
(b11617) the Q3_K_L file loaded and answered at about 115 tokens per second, with this command before
`-np 1 --cache-ram 0` were added.

Images: the vision projector is a separate file, converted from the original weights; `mmproj-F16.gguf` is the same
projector in F16. Send the image as a data URL in an `image_url` part of the user message. On 20 chart questions the
Q3_K_L file with the BF16 projector got 7 right (7 with the F16 one), against 2 for Unsloth's UD-Q2_K_XL with Unsloth's
projector ([results page](RESULTS.md), Image questions). The projector also holds Gemma's audio encoder, which was not
tested.

```bash
hf download turintech/gemma-4-E2B-it-Artemis-GGUF mmproj-BF16.gguf --local-dir .
llama-server -m gemma-4-E2B-it-Artemis-Q3_K_L.gguf --mmproj mmproj-BF16.gguf --port 8080 -c 8192 --jinja
```

Faster generation: `mtp-gemma-4-E2B-it-Artemis.gguf` is Google's drafter for this model
([gemma-4-E2B-it-qat-q4_0-unquantized-assistant](https://huggingface.co/google/gemma-4-E2B-it-qat-q4_0-unquantized-assistant),
revision `ebc7e1a`), converted to GGUF and quantized to Q4_0. It drafts the next tokens for the main file to check and
does not run on its own. With `--spec-type draft-mtp`, `-hf` downloads it as well; the same file is in the `MTP/`
folder as `MTP/mtp-gemma-4-E2B-it-Artemis-Q4_0.gguf`.

```bash
llama-server -hf turintech/gemma-4-E2B-it-Artemis-GGUF:Q3_K_L --spec-type draft-mtp --port 8080 -c 8192 --jinja
```

```bash
hf download turintech/gemma-4-E2B-it-Artemis-GGUF mtp-gemma-4-E2B-it-Artemis.gguf --local-dir .
llama-server -m gemma-4-E2B-it-Artemis-Q3_K_L.gguf -md mtp-gemma-4-E2B-it-Artemis.gguf --spec-type draft-mtp --port 8080 -c 8192 --jinja
```

On an RTX 5090 it raised generation from 360.2 to 571.5 tokens per second on 30 fixed prompts ([results
page](RESULTS.md), MTP). Greedy replies are not always word for word the same with it on: all 10 tool-call replies
matched, and 1 of the 20 chat and code replies did. `--mmproj` and `-md` can be combined.

Ollama: the package `turintech/gemma-4-e2b-it-artemis` holds the main files only. The Files table gives a tag for each
file; `latest` is the Q3_K_L file, and the size tags of the first card (`2.3gb`, `2.2gb` and `2.1gb`) still point at the
Q3_K_L, Q3_K_M and IQ3_XXS files. For images, Ollama 0.40.11 or newer can pull from Hugging Face, which brings the
repository's projector along:

```bash
ollama run hf.co/turintech/gemma-4-E2B-it-Artemis-GGUF:Q3_K_L
```

With Ollama 0.40.11 on 26 October 2026, the same kind of pull from Unsloth's repository of this checkpoint
(`hf.co/unsloth/gemma-4-E2B-it-qat-GGUF:UD-Q4_K_XL`) brought its projector along and `ollama show` listed vision. A
local package of our Q3_K_L file and `mmproj-F16.gguf` (two `FROM` lines, `PARAMETER num_ctx 8192`) listed vision,
answered 8 of the 20 chart questions and returned `get_weather` with Paris and celsius for a tool request. The
quality results on this card were measured with llama.cpp; importing a file into Ollama does not establish the same
results or compatibility with every Ollama version.

</details>

<!-- v2-results:start -->
## Results

![Tool calls right on 258 BFCL live_simple tasks for our four files, the original and three public files, with download sizes.](assets/comparison.png)

| File | Size | Tool calls (of 258) | GSM8K (of 250) | MMLU-Pro (of 280) | IFEval (of 539) |
| --- | --- | --- | --- | --- | --- |
| [**TurinTech Q3_K_L**](https://huggingface.co/turintech/gemma-4-E2B-it-Artemis-GGUF/resolve/main/gemma-4-E2B-it-Artemis-Q3_K_L.gguf) | 2.31 GB | **196** | 221 | 57 | 410 |
| [**TurinTech Q3_K_M**](https://huggingface.co/turintech/gemma-4-E2B-it-Artemis-GGUF/resolve/main/gemma-4-E2B-it-Artemis-Q3_K_M.gguf) | 2.20 GB | 195 | 217 | 60 | 415 |
| [**TurinTech IQ3_XXS**](https://huggingface.co/turintech/gemma-4-E2B-it-Artemis-GGUF/resolve/main/gemma-4-E2B-it-Artemis-IQ3_XXS.gguf) | 2.05 GB | 195 | 219 | 57 | 410 |
| [**TurinTech IQ2_M**](https://huggingface.co/turintech/gemma-4-E2B-it-Artemis-GGUF/resolve/main/gemma-4-E2B-it-Artemis-IQ2_M.gguf) | 1.78 GB | 193 | 223 | 56 | 411 |
| Unsloth UD-Q4_K_XL | 2.62 GB | 192 | 223 | 56 | 419 |
| Google Q4_0 | 3.35 GB | 191 | 218 | **61** | 410 |
| bartowski Q4_K_M | 3.46 GB | **196** | **229** | 56 | 427 |
| Unsloth UD-Q2_K_XL (not like for like) | 2.19 GB | 64 | 107 | 41 | 286 |
| BF16 original | 9.27 GB | 194 | 220 | 59 | **428** |

The records of how the files were chosen do not mention these item sets, except that 5 of the 250 GSM8K problems, 5 of the 280 MMLU-Pro questions and 16 of the 539 IFEval prompts are in the task sample that chose our first three files ([How it was tested](#how-it-was-tested)); bold marks the best in each task column. After correcting for 24 comparisons named before the fresh run, no test separated our Q3_K_L from the original, Google's Q4_0, Unsloth's UD-Q4_K_XL or bartowski's Q4_K_M; the closest case is IFEval against the original (410 against 428, p 0.003 before the correction, 0.070 after). Every quantized file in the table, ours included, followed fewer IFEval prompts than the original's 428 (410 to 419 for ours, Google's Q4_0 and Unsloth's UD-Q4_K_XL, 427 for bartowski's, 286 for Unsloth's UD-Q2_K_XL). Our IQ2_M is ahead of Unsloth's UD-Q2_K_XL on GSM8K, tool calls and IFEval after the correction, but that file collapses under this llama.cpp build and the first card said its source checkpoint is not confirmed, so the comparison is not like for like. bartowski's Q4_K_M is made from google/gemma-4-E2B-it rather than the QAT checkpoint, so its tasks compare fairly and its closeness to this original does not. MMLU-Pro allowed 8 output tokens for the answer letter; a reply that began working the problem instead was cut off and counts as wrong, 127 times for our Q3_K_L and 123 for the original. mradermacher's i1-IQ3_XXS (2.65 GB) is on the results page. [Full results, memory and method](RESULTS.md).
<!-- v2-results:end -->

<!-- v2-files:start -->
## Files

| File | Size | Peak CPU memory | Use it for |
| --- | --- | --- | --- |
| [`gemma-4-E2B-it-Artemis-Q3_K_L.gguf`](https://huggingface.co/turintech/gemma-4-E2B-it-Artemis-GGUF/resolve/main/gemma-4-E2B-it-Artemis-Q3_K_L.gguf) | 2.31 GB | 3.6 GiB | Default: closest to the original among our files, Ollama tag `q3_k_l` (latest) |
| [`gemma-4-E2B-it-Artemis-Q3_K_M.gguf`](https://huggingface.co/turintech/gemma-4-E2B-it-Artemis-GGUF/resolve/main/gemma-4-E2B-it-Artemis-Q3_K_M.gguf) | 2.20 GB | 3.5 GiB | Smaller download, Ollama tag `q3_k_m` |
| [`gemma-4-E2B-it-Artemis-IQ3_XXS.gguf`](https://huggingface.co/turintech/gemma-4-E2B-it-Artemis-GGUF/resolve/main/gemma-4-E2B-it-Artemis-IQ3_XXS.gguf) | 2.05 GB | 3.4 GiB | Smaller: under 2.1 GB, Ollama tag `iq3_xxs` |
| [`gemma-4-E2B-it-Artemis-IQ2_M.gguf`](https://huggingface.co/turintech/gemma-4-E2B-it-Artemis-GGUF/resolve/main/gemma-4-E2B-it-Artemis-IQ2_M.gguf) | 1.78 GB | 3.1 GiB | Smallest download (1.78 GB), Ollama tag `1.8gb` |
| [`mmproj-BF16.gguf`](https://huggingface.co/turintech/gemma-4-E2B-it-Artemis-GGUF/resolve/main/mmproj-BF16.gguf) | 987 MB |  | Image input, with `--mmproj` |
| [`mmproj-F16.gguf`](https://huggingface.co/turintech/gemma-4-E2B-it-Artemis-GGUF/resolve/main/mmproj-F16.gguf) | 986 MB |  | Image input, with `--mmproj` |
| [`MTP/mtp-gemma-4-E2B-it-Artemis-Q4_0.gguf`](https://huggingface.co/turintech/gemma-4-E2B-it-Artemis-GGUF/resolve/main/MTP/mtp-gemma-4-E2B-it-Artemis-Q4_0.gguf) | 77 MB |  | Faster generation (MTP companion) |
| [`mtp-gemma-4-E2B-it-Artemis.gguf`](https://huggingface.co/turintech/gemma-4-E2B-it-Artemis-GGUF/resolve/main/mtp-gemma-4-E2B-it-Artemis.gguf) | 77 MB |  | Faster generation (MTP companion) |

The vision projector and the MTP drafter are optional. The drafter is there twice, in `MTP/` and at the top level, where `-hf` finds it. The IQ2_M label is extrapolated below the reference ladder (How it was made). The IQ2_M file's peak was measured on 28 October with the same settings, the other three as follows. Peak CPU memory measured on AMD Ryzen 9 5900X, CPU only, 12 threads, llama.cpp b11617 CPU build (g++ 9.4.0), -c 8192 -np 1 --cache-ram 0 --jinja (one slot, prompt cache off), the first 25 items of each core task, 21 to 22 October 2026; the peak counts the parts of the memory-mapped model file that were read. Without --cache-ram 0, llama-server's default 8 GiB prompt cache made memory grow to 11.8 GiB over the full task suite. Without a tag, `-hf` and `hf.co` fetch `gemma-4-E2B-it-Artemis-IQ2_M.gguf`, not the default file, so always add the tag.
<!-- v2-files:end -->

<!-- v2-pick:start -->
## Pick this model

- **Good for** chat, tool calls and maths with thinking off on a CPU, in a 2.31 GB download that peaked at 3.6 GiB of memory with the Run it command's settings; image input through the projector was checked on a GPU.
- **Pick another file** when a 2.62 GB download fits: Unsloth's UD-Q4_K_XL is closer to the original (KL .0016 against our .0101 on WikiText-2) and followed 419 of 539 IFEval prompts against our 410, a gap the tests did not separate. If 3.46 GB fits, bartowski's Q4_K_M, made from the non-QAT model, got the most GSM8K problems (229 against our 221) and 427 IFEval prompts; no corrected test separated it from ours either. For the smallest download, our IQ2_M (1.78 GB) got 223 of 250 GSM8K problems, 193 of 258 tool calls and 411 of 539 IFEval prompts; no corrected test separated it from Google's Q4_0, and it is further from the original by KL (.0808 against .0101 on WikiText-2).
<!-- v2-pick:end -->

## How it was made

Built with [Artemis](https://www.turintech.ai/product/overview), TurinTech's optimisation platform, from Google's
quantisation-aware (QAT) checkpoint
[google/gemma-4-E2B-it-qat-q4_0-unquantized](https://huggingface.co/google/gemma-4-E2B-it-qat-q4_0-unquantized)
(revision `6befbac`), which Google trained to hold up well at low precision. The four files mix Google's Q4_0 tensors
with lower-precision types, so their labels are size classes, the smallest standard llama.cpp quant whose typical bits
per weight are at least the file's: Q3_K_L averages 3.96 bits per weight, Q3_K_M 3.77, IQ3_XXS 3.52 and IQ2_M 3.05.
The IQ2_M file sits below the lowest step of that scale, so its label is extrapolated and is an approximate size
class ([results page](RESULTS.md), File names). The `general.file_type` field inside every file reads Q4_0, and stock
llama.cpp, Ollama and LM Studio run them. The vision and audio input layers are converted to the separate projector
files, and Google's drafter model to the MTP file; neither is changed otherwise.

## How it was tested

Every file in the Results table ran on an AMD Ryzen 9 5900X, CPU only, with llama.cpp b11617 built with g++ 9.4.0,
each file's own chat template, greedy decoding and thinking off. [The first
card](https://huggingface.co/turintech/gemma-4-E2B-it-Artemis-GGUF/blob/13a1c266e43df6e184779f8bc446ca6c66dca152/README.md)
records that the Q3_K_L, Q3_K_M and IQ3_XXS files were chosen on closeness to the original on 20 fixed documents, 50
greedy prompts and a 310-item task sample from seven task sets, and that the IQ2_M file was chosen on 25 October by a
rule fixed in advance on BFCL simple items 200 to 399 and GSM8K test items 250 to 499 after a search on development
texts. The Results table uses other item sets: GSM8K test items 1069 to 1318, a new MMLU-Pro sample, BFCL live_simple
and IFEval. Those records do not mention them, except that 5 of the GSM8K problems, 5 of the MMLU-Pro questions and 16
of the IFEval prompts are in the 310-item sample (reported, not removed), so they neither show nor rule out a part for
the rest in the choice. IFEval is scored on 539 of its 541 prompts because two ask for a count of a punctuation mark
that the upstream checker scores at random. The [results page](RESULTS.md) has the method, the full tables with
mradermacher's file, the core suite of 20 to 21 October (closeness on two texts, 400 tool calls, GSM8K, MMLU-Pro,
IFEval and memory with and without the prompt cache), the 12 October run the first card was published with, the
confirmation panel that chose the IQ2_M file, and the image, MTP and memory checks of the companion files.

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

### Protocol `ryzen5900x-2026-10-20`

AMD Ryzen 9 5900X, 20 to 21 October 2026, with two rows added on 28 October.

- Reference: BF16 GGUF conversion of google/gemma-4-E2B-it-qat-q4_0-unquantized revision 6befbaca7398925921802abd1f277b495b78b738 (text only, 9,273,528,288 bytes), converted with llama.cpp b11617, SHA-256 34b7d7e9febe8b5ce6d632901f0fc2fc4113699123ac3bbdbf1fefa54c45d59a
- Text `wiki`: WikiText-2 test; dataset: Salesforce/wikitext at `b08601e04326c79dfdd32d625aee71d232d685c3`; config: wikitext-2-raw-v1; split: test; chunks: 40; context (tokens): 512; text SHA-256: bbf94c53a05abe9ee670d3b6343608095822c85e26de37c70b24fc571964574a
- Text `chat`: OpenAssistant validation conversations (English threads as User/Assistant text); dataset: OpenAssistant/oasst1 at `fdf72ae0827c1cda404aff25b6603abec9e3399b`; split: validation; chunks: 40; context (tokens): 512; text SHA-256: 0a3499a7eaead8f4a40655a868e7faee1ee664e258d09a77cd8f3d97216fc8b7
- Tool: `llama-perplexity --kl-divergence` against the reference's saved log-probabilities, chunks of 512 tokens; Mean KLD and Same top p are llama.cpp's own summary lines
- llama.cpp build: b11617 (commit 14310190cd0a0c831fe949ac8cbedd8abdc90695)
- Command: `llama-perplexity -m <file.gguf> -f <text> --kl-divergence-base <reference-text.kld> --kl-divergence -c 512 --chunks 40 -t 12 -ngl 0`; the reference logs were written with the same command without `--kl-divergence`. Reconstructed from the committed copy of our scoring script with the recorded 40 chunks, not from a record of the exact run
- Hardware: AMD Ryzen 9 5900X, CPU only, 12 threads
- Settings: CPU only; the KL command sets no flash attention or KV cache flags, so llama-perplexity's defaults applied (the flash attention and F16 KV settings on the card are for the task runs)
- KL unit: nats (natural log)
- Measured by: TurinTech downloaded the Google, Unsloth, mradermacher and bartowski files at the revisions below, checked each by SHA-256 and measured every file in this table with the same reference, binary and machine; the IQ2_M and UD-Q2_K_XL rows were measured on 28 October against the same saved reference log-probabilities as the rows of 20 and 21 October. bartowski's file is made from google/gemma-4-E2B-it, not from the QAT checkpoint, so its values are against a reference it was not made from; Unsloth's UD-Q2_K_XL collapses under this build (fluent but wrong replies on every task) and its values stand as measured
- Selection: the records of how the first three files were chosen name 20 fixed chat and multilingual documents as the closeness tier (the 12 October protocol below) and do not mention these two texts; for the IQ2_M file, the search's development texts are not named in its records, so whether they include these two texts is not known
- Source, on the results page: the table columns "KL wiki / chat", "Same next token, wiki / chat"
- Notes: the first card said Unsloth's UD-Q2_K_XL may come from a different source checkpoint (not like for like); the task results of the same runs are on the results page
- Comparison files: Google: `google/gemma-4-E2B-it-qat-q4_0-gguf` at `675cff42a74c`, `gemma-4-E2B_q4_0-it.gguf`, SHA-256 fa401b55b07ee70a54c6dae3903c783a6e65064312529ea57175cb5f8dec6634; Unsloth: `unsloth/gemma-4-E2B-it-qat-GGUF` at `66a399f68ddd`, `gemma-4-E2B-it-qat-UD-Q4_K_XL.gguf`, SHA-256 e531007218dfab990486a5de7676a6932d6ea8dea233d1f698d7c21cf8a16889; Unsloth: `unsloth/gemma-4-E2B-it-qat-GGUF` at `66a399f68ddd`, `gemma-4-E2B-it-qat-UD-Q2_K_XL.gguf`, SHA-256 0a5bbc20f91f92da96ab4870fa71b356c45b8500a7b8b9c3e0eb48359b72da28; mradermacher: `mradermacher/gemma-4-E2B-it-qat-q4_0-unquantized-i1-GGUF` at `62734e900a7a`, `gemma-4-E2B-it-qat-q4_0-unquantized.i1-IQ3_XXS.gguf`, SHA-256 7ad5b1248d53f7d1d6aac2aee31bea5c02b71dc50c484418c55e76fa31cd5d72; bartowski: `bartowski/google_gemma-4-E2B-it-GGUF` at `81012ba`, `google_gemma-4-E2B-it-Q4_K_M.gguf`, SHA-256 923c4c86177d2ee173a7f5b4fa3d0ac65f5962ab15e6d6a5bc250aec4fd7bf7e

Protocol `ryzen5900x-2026-10-20`, text `wiki` (WikiText-2 test):

| File | Repository | Measured by | Size (GB) | Size (bytes) | Mean KLD (nats) | Same top p (top-1 agreement, %) |
| --- | --- | --- | --- | --- | --- | --- |
| `gemma-4-E2B-it-qat-bf16.gguf` | `google/gemma-4-E2B-it-qat-q4_0-unquantized` at `6befbaca7398` | reference | 9.27 | 9273528288 | reference | reference |
| `gemma-4-E2B-it-Artemis-Q3_K_L.gguf` | `turintech/gemma-4-E2B-it-Artemis-GGUF` at `52ba23e` | TurinTech | 2.31 | 2308419584 | 0.0101 | 95.5 |
| `gemma-4-E2B-it-Artemis-Q3_K_M.gguf` | `turintech/gemma-4-E2B-it-Artemis-GGUF` at `52ba23e` | TurinTech | 2.20 | 2198319104 | 0.0138 | 94.7 |
| `gemma-4-E2B-it-Artemis-IQ3_XXS.gguf` | `turintech/gemma-4-E2B-it-Artemis-GGUF` at `52ba23e` | TurinTech | 2.05 | 2051518464 | 0.0273 | 93.0 |
| `gemma-4-E2B-it-Artemis-IQ2_M.gguf` | `turintech/gemma-4-E2B-it-Artemis-GGUF` at `13a1c266e43d` | TurinTech | 1.78 | 1780060160 | 0.0808 | 88.3 |
| `gemma-4-E2B_q4_0-it.gguf` | `google/gemma-4-E2B-it-qat-q4_0-gguf` at `675cff42a74c` | TurinTech | 3.35 | 3349516256 | 0.0524 | 89.0 |
| `gemma-4-E2B-it-qat-UD-Q4_K_XL.gguf` | `unsloth/gemma-4-E2B-it-qat-GGUF` at `66a399f68ddd` | TurinTech | 2.62 | 2620370976 | 0.0016 | 98.0 |
| `gemma-4-E2B-it-qat-UD-Q2_K_XL.gguf` | `unsloth/gemma-4-E2B-it-qat-GGUF` at `66a399f68ddd` | TurinTech | 2.19 | 2186186784 | 1.39 | 50.5 |
| `gemma-4-E2B-it-qat-q4_0-unquantized.i1-IQ3_XXS.gguf` | `mradermacher/gemma-4-E2B-it-qat-q4_0-unquantized-i1-GGUF` at `62734e900a7a` | TurinTech | 2.65 | 2648083584 | 0.6297 | 65.0 |
| `google_gemma-4-E2B-it-Q4_K_M.gguf` | `bartowski/google_gemma-4-E2B-it-GGUF` at `81012ba` | TurinTech | 3.46 | 3462680032 | 0.5098 | 77.4 |

Protocol `ryzen5900x-2026-10-20`, text `chat` (OpenAssistant validation conversations (English threads as User/Assistant text)):

| File | Repository | Measured by | Size (GB) | Size (bytes) | Mean KLD (nats) | Same top p (top-1 agreement, %) |
| --- | --- | --- | --- | --- | --- | --- |
| `gemma-4-E2B-it-qat-bf16.gguf` | `google/gemma-4-E2B-it-qat-q4_0-unquantized` at `6befbaca7398` | reference | 9.27 | 9273528288 | reference | reference |
| `gemma-4-E2B-it-Artemis-Q3_K_L.gguf` | `turintech/gemma-4-E2B-it-Artemis-GGUF` at `52ba23e` | TurinTech | 2.31 | 2308419584 | 0.0068 | 96.9 |
| `gemma-4-E2B-it-Artemis-Q3_K_M.gguf` | `turintech/gemma-4-E2B-it-Artemis-GGUF` at `52ba23e` | TurinTech | 2.20 | 2198319104 | 0.0087 | 96.5 |
| `gemma-4-E2B-it-Artemis-IQ3_XXS.gguf` | `turintech/gemma-4-E2B-it-Artemis-GGUF` at `52ba23e` | TurinTech | 2.05 | 2051518464 | 0.0161 | 95.2 |
| `gemma-4-E2B-it-Artemis-IQ2_M.gguf` | `turintech/gemma-4-E2B-it-Artemis-GGUF` at `13a1c266e43d` | TurinTech | 1.78 | 1780060160 | 0.0518 | 91.3 |
| `gemma-4-E2B_q4_0-it.gguf` | `google/gemma-4-E2B-it-qat-q4_0-gguf` at `675cff42a74c` | TurinTech | 3.35 | 3349516256 | 0.0401 | 92.0 |
| `gemma-4-E2B-it-qat-UD-Q4_K_XL.gguf` | `unsloth/gemma-4-E2B-it-qat-GGUF` at `66a399f68ddd` | TurinTech | 2.62 | 2620370976 | 0.0012 | 98.4 |
| `gemma-4-E2B-it-qat-UD-Q2_K_XL.gguf` | `unsloth/gemma-4-E2B-it-qat-GGUF` at `66a399f68ddd` | TurinTech | 2.19 | 2186186784 | 1.00 | 60.7 |
| `gemma-4-E2B-it-qat-q4_0-unquantized.i1-IQ3_XXS.gguf` | `mradermacher/gemma-4-E2B-it-qat-q4_0-unquantized-i1-GGUF` at `62734e900a7a` | TurinTech | 2.65 | 2648083584 | 0.4873 | 71.1 |
| `google_gemma-4-E2B-it-Q4_K_M.gguf` | `bartowski/google_gemma-4-E2B-it-GGUF` at `81012ba` | TurinTech | 3.46 | 3462680032 | 0.5064 | 81.4 |

### Protocol `ryzen9950x-2026-10-12`

AMD Ryzen 9 9950X, 12 October 2026 (the run the first card was published with).

- Reference: BF16 GGUF conversion of google/gemma-4-E2B-it-qat-q4_0-unquantized revision 6befbaca7398925921802abd1f277b495b78b738 (540 text tensors checked byte for byte against the original), converted with llama.cpp commit 0504396, SHA-256 29495ea57fa7db28292024529ca5d59b24f0d8fd1f610735173b25004fa27ef9
- Text `fixed`: 20 fixed documents, 10 chat and 10 multilingual (quality pack v1, fuller tier); dataset: HuggingFaceH4/ultrachat_200k (test_sft) and CohereForAI/aya_dataset (test); split: test_sft (chat), test (multilingual); chunks: 20 documents, last 32 positions of each; context (tokens): up to 8192 (each document after its own preceding text); scored tokens: 640
- Tool: our quality-pack script, which reads llama.cpp logits through its C API: for each of 20 fixed documents it scores the last 32 next-token distributions after the document's own preceding text. Mean KLD is the mean over these 640 positions of KL(reference || file) over the full vocabulary, natural log, with the reference log-probabilities stored as 32-bit floats; Same top p is the share of positions where the file and the reference pick the same most likely token
- llama.cpp build: commit 0504396140d1c882f5f6ee34466a42db7ae90114
- Command: `run.py --config <quality config> --candidate <file.gguf> --same-checkpoint --runtime-json <runtime> --tiers fuller --metrics-output <out.json>` (our quality-pack script; it is not published)
- Hardware: AMD Ryzen 9 9950X, CPU only
- Settings: CPU only, 8 threads pinned to CPUs 0 to 7, batch 512, micro-batch 128 for the files and 512 for the reference, F16 K and V cache, flash attention on, thinking off; every file gets the reference's prompt token ids, chat template and end-of-generation ids
- KL unit: nats (natural log)
- Measured by: TurinTech measured every file in this table on the same machine against the same reference. Our three files were measured on builds whose header metadata was rewritten afterwards when they were named, so the published files differ from the measured ones by 32 to 288 bytes of metadata
- Selection: this text tier is the screening tier the first three files were chosen on, so it favours them
- Source, on the results page: the table columns "KL", "Same next token"
- Notes: the first card said Unsloth's UD-Q2_K_XL may come from a different source checkpoint (not like for like); the IQ2_M file was added on 25 October and has no measurement in this run
- Comparison files: mradermacher: `mradermacher/gemma-4-E2B-it-qat-q4_0-unquantized-i1-GGUF` at `62734e900a7a`, `gemma-4-E2B-it-qat-q4_0-unquantized.i1-IQ3_XXS.gguf`, SHA-256 7ad5b1248d53f7d1d6aac2aee31bea5c02b71dc50c484418c55e76fa31cd5d72; Unsloth: `unsloth/gemma-4-E2B-it-qat-GGUF` at `66a399f68ddd`, `gemma-4-E2B-it-qat-UD-Q4_K_XL.gguf`, SHA-256 e531007218dfab990486a5de7676a6932d6ea8dea233d1f698d7c21cf8a16889; mradermacher: `mradermacher/gemma-4-E2B-it-qat-q4_0-unquantized-i1-GGUF` at `62734e900a7a`, `gemma-4-E2B-it-qat-q4_0-unquantized.i1-IQ2_M.gguf`, SHA-256 8d8c663cd6b102c8afe075f1772ea076513a7ec5b4b27272249083dc99b53c5f; mradermacher: `mradermacher/gemma-4-E2B-it-qat-q4_0-unquantized-i1-GGUF` at `62734e900a7a`, `gemma-4-E2B-it-qat-q4_0-unquantized.i1-IQ2_S.gguf`, SHA-256 82307d29c1dd90ba5f27acd7d12395edd8bc1b7658b338f7ed7361503c206e13; mradermacher: `mradermacher/gemma-4-E2B-it-qat-q4_0-unquantized-i1-GGUF` at `62734e900a7a`, `gemma-4-E2B-it-qat-q4_0-unquantized.i1-IQ2_XXS.gguf`, SHA-256 6def39965ed532e529a1f572bd01bdbb7a63f5eef04b24be66b6c035fb00afae; Unsloth: `unsloth/gemma-4-E2B-it-qat-GGUF` at `66a399f68ddd`, `gemma-4-E2B-it-qat-UD-Q2_K_XL.gguf`, SHA-256 0a5bbc20f91f92da96ab4870fa71b356c45b8500a7b8b9c3e0eb48359b72da28

Protocol `ryzen9950x-2026-10-12`, text `fixed` (20 fixed documents, 10 chat and 10 multilingual (quality pack v1, fuller tier)):

| File | Repository | Measured by | Size (GB) | Size (bytes) | Mean KLD (nats) | Same top p (top-1 agreement, %) |
| --- | --- | --- | --- | --- | --- | --- |
| BF16 GGUF of google/gemma-4-E2B-it-qat-q4_0-unquantized | `google/gemma-4-E2B-it-qat-q4_0-unquantized` at `6befbaca7398` | reference | 9.3 | n/a | reference | reference |
| `gemma-4-E2B-it-qat-q4_0-unquantized.i1-IQ3_XXS.gguf` | `mradermacher/gemma-4-E2B-it-qat-q4_0-unquantized-i1-GGUF` at `62734e900a7a` | TurinTech | 2.65 | 2648083584 | 0.594 | 64.4 |
| `gemma-4-E2B-it-qat-UD-Q4_K_XL.gguf` | `unsloth/gemma-4-E2B-it-qat-GGUF` at `66a399f68ddd` | TurinTech | 2.62 | 2620370976 | 0.0014 | 98.3 |
| `gemma-4-E2B-it-qat-q4_0-unquantized.i1-IQ2_M.gguf` | `mradermacher/gemma-4-E2B-it-qat-q4_0-unquantized-i1-GGUF` at `62734e900a7a` | TurinTech | 2.55 | 2553171072 | 1.84 | 49.1 |
| `gemma-4-E2B-it-qat-q4_0-unquantized.i1-IQ2_S.gguf` | `mradermacher/gemma-4-E2B-it-qat-q4_0-unquantized-i1-GGUF` at `62734e900a7a` | TurinTech | 2.50 | 2500480128 | 1.20 | 54.5 |
| `gemma-4-E2B-it-qat-q4_0-unquantized.i1-IQ2_XXS.gguf` | `mradermacher/gemma-4-E2B-it-qat-q4_0-unquantized-i1-GGUF` at `62734e900a7a` | TurinTech | 2.42 | 2421247104 | 1.94 | 45.0 |
| `gemma-4-E2B-it-Artemis-Q3_K_L.gguf` | `turintech/gemma-4-E2B-it-Artemis-GGUF` | TurinTech | 2.31 | 2308419584 | 0.016 | 95.8 |
| `gemma-4-E2B-it-Artemis-Q3_K_M.gguf` | `turintech/gemma-4-E2B-it-Artemis-GGUF` | TurinTech | 2.20 | 2198319104 | 0.022 | 93.1 |
| `gemma-4-E2B-it-qat-UD-Q2_K_XL.gguf` | `unsloth/gemma-4-E2B-it-qat-GGUF` at `66a399f68ddd` | TurinTech | 2.19 | 2186186784 | 1.35 | 52.0 |
| `gemma-4-E2B-it-Artemis-IQ3_XXS.gguf` | `turintech/gemma-4-E2B-it-Artemis-GGUF` | TurinTech | 2.05 | 2051518464 | 0.037 | 91.6 |

</details>
<!-- closeness:end -->

<!-- v2-checksums:start -->
<details>
<summary>File checksums</summary>

| File | Bytes | sha256 |
| --- | --- | --- |
| `gemma-4-E2B-it-Artemis-Q3_K_L.gguf` | 2,308,419,584 | `1e207a449e37ea902de237aba1158f960a91bd344bee6edc5b0aa0dbce015621` |
| `gemma-4-E2B-it-Artemis-Q3_K_M.gguf` | 2,198,319,104 | `6bdb901ce3c468c626c5481076b9c56bc69a35fc3ad08c78b2b6cbede5cbd9da` |
| `gemma-4-E2B-it-Artemis-IQ3_XXS.gguf` | 2,051,518,464 | `66b7eebe3316775b6e0194b3b4da2888c32830d3c7e3c749b1e861d121e97aa9` |
| `gemma-4-E2B-it-Artemis-IQ2_M.gguf` | 1,780,060,160 | `61ecb5b0d2854afbc1436db7598465f77ccf63ec62210e75cc761e09ecb6d729` |
| `mmproj-BF16.gguf` | 986,833,600 | `6edd6072bc0936fa78feca299fe1b4a0a710083fdb75eaeae4e21757d259a245` |
| `mmproj-F16.gguf` | 985,653,952 | `35be86a206b3573bd149e59b0ea8d8c371dab6f407e1b3f4f73d6408ff6ce6bf` |
| `MTP/mtp-gemma-4-E2B-it-Artemis-Q4_0.gguf` | 76,537,248 | `8447bbbec11b12c24b4e31f06339a417fa7797c3eb989fdeab1d381fa7ef859a` |
| `mtp-gemma-4-E2B-it-Artemis.gguf` | 76,537,248 | `8447bbbec11b12c24b4e31f06339a417fa7797c3eb989fdeab1d381fa7ef859a` |

</details>
<!-- v2-checksums:end -->

<!-- v2-footer:start -->
---

<div align="center">

[Artemis](https://www.turintech.ai/product/overview) is TurinTech's optimisation platform: teams use it to make their own models smaller and faster, or to optimise their code.

[All our models](https://www.turintech.ai/models) · [LinkedIn](https://www.linkedin.com/company/turintechai) · [Questions and requests](https://huggingface.co/spaces/turintech/README/discussions/1)

<sub>Apache-2.0, as released by Google ([licence](https://ai.google.dev/gemma/docs/gemma_4_license)); see `LICENSE` and `NOTICE`. An independent TurinTech release, not affiliated with or endorsed by Google. When serving these files to others, for example through an API, an inference provider or OpenRouter, we'd appreciate a mention of TurinTech (turintech.ai) as the source of the quantization.</sub>

These files keep improving.

</div>
<!-- v2-footer:end -->
