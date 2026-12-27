---
license: apache-2.0
license_link: https://ai.google.dev/gemma/docs/gemma_4_license
base_model: google/gemma-4-E4B-it-qat-q4_0-unquantized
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
- name: gemma-4-E4B-it-Artemis-GGUF
  results:
  - task:
      type: text-generation
      name: Text generation
    dataset:
      type: gorilla-llm/Berkeley-Function-Calling-Leaderboard
      name: BFCL live
    metrics:
    - type: tool_calls_right
      value: 194
      name: Tool calls (of 258)
    source:
      name: TurinTech
      url: https://huggingface.co/turintech/gemma-4-E4B-it-Artemis-GGUF#results
  - task:
      type: text-generation
      name: Text generation
    dataset:
      type: openai/gsm8k
      name: GSM8K, last 250
    metrics:
    - type: gsm8k_right
      value: 236
      name: Correct (of 250)
    source:
      name: TurinTech
      url: https://huggingface.co/turintech/gemma-4-E4B-it-Artemis-GGUF#results
  - task:
      type: text-generation
      name: Text generation
    dataset:
      type: TIGER-Lab/MMLU-Pro
      name: MMLU-Pro sample
    metrics:
    - type: mmlu_pro_right
      value: 97
      name: Correct (of 280)
    source:
      name: TurinTech
      url: https://huggingface.co/turintech/gemma-4-E4B-it-Artemis-GGUF#results
  - task:
      type: text-generation
      name: Text generation
    dataset:
      type: google/IFEval
      name: IFEval
    metrics:
    - type: ifeval_followed
      value: 449
      name: Followed (of 539)
    source:
      name: TurinTech
      url: https://huggingface.co/turintech/gemma-4-E4B-it-Artemis-GGUF#results
---

<!-- v2-header:start -->
<div align="center">

<a href="https://www.turintech.ai"><img src="https://huggingface.co/turintech/gemma-4-E4B-it-Artemis-GGUF/resolve/main/assets/turintech-logo-v2.png" width="360" alt="TurinTech"></a>

<em>TurinTech models, built with Artemis</em>

<h3 align="center" style="justify-content: center;">Google's Gemma 4 E4B for chat and tool calls on a CPU, compressed with Artemis from the QAT checkpoint</h3>

<div style="display: flex; flex-wrap: wrap; justify-content: center; align-items: center; gap: 6px;">
<a href="https://www.turintech.ai"><img src="https://huggingface.co/turintech/gemma-4-E4B-it-Artemis-GGUF/resolve/main/assets/buttons/artemis.png" width="84" alt="Artemis"></a>
<a href="https://huggingface.co/turintech"><img src="https://huggingface.co/turintech/gemma-4-E4B-it-Artemis-GGUF/resolve/main/assets/buttons/other-models.png" width="122" alt="Other TurinTech models on Hugging Face"></a>
<a href="https://ollama.com/turintech/gemma-4-e4b-it-artemis"><img src="https://huggingface.co/turintech/gemma-4-E4B-it-Artemis-GGUF/resolve/main/assets/buttons/ollama.png" width="78" alt="Run it with Ollama"></a>
<a href="https://lmstudio.ai/turintech/gemma-4-e4b-it-artemis"><img src="https://huggingface.co/turintech/gemma-4-E4B-it-Artemis-GGUF/resolve/main/assets/buttons/lm-studio.png" width="99" alt="Run it in LM Studio"></a>
<a href="https://discord.gg/5mCDSyU9sT"><img src="https://huggingface.co/turintech/gemma-4-E4B-it-Artemis-GGUF/resolve/main/assets/buttons/discord.png" width="83" alt="TurinTech on Discord"></a>
<a href="https://www.linkedin.com/company/turintechai"><img src="https://huggingface.co/turintech/gemma-4-E4B-it-Artemis-GGUF/resolve/main/assets/buttons/turintech.png" width="98" alt="TurinTech on LinkedIn"></a>
</div>

| Download | CPU memory | Tool calls right, BFCL live |
| :---: | :---: | :---: |
| **4.22 GB** | **6.8 GiB** (original 9.2 GiB) | **194 of 258** (original 192) |

</div>
<!-- v2-header:end -->

## Run it

```bash
llama-server -hf turintech/gemma-4-E4B-it-Artemis-GGUF:Q4_0 --no-mmproj -np 1 --cache-ram 0 --port 8080 -c 8192 --jinja
```

<!-- v2-apps:start -->
Ollama: `ollama run turintech/gemma-4-e4b-it-artemis` &nbsp;·&nbsp; LM Studio: [`turintech/gemma-4-e4b-it-artemis`](https://lmstudio.ai/turintech/gemma-4-e4b-it-artemis)
<!-- v2-apps:end -->

Needs llama.cpp with Gemma 4 support (the Results table and the memory figures were measured with b11617; the projector
and the MTP drafter were converted, checked and measured with b11889). Without `--no-mmproj`, `-hf` also downloads the
990 MB vision projector and loads it (images, below). `-np 1` keeps one slot and `--cache-ram 0` turns off
llama-server's prompt cache in RAM (8 GiB by default): the 6.8 GiB of CPU memory on this card was measured that way,
text only, and with the default cache memory grew to 15.1 GiB over the tool-call, maths and MMLU-Pro runs. The chat
template turns thinking on by default: the server returns it in `message.reasoning_content` and the answer in
`message.content`, so allow enough output tokens (about 1,500), or send
`"chat_template_kwargs": {"enable_thinking": false}` to turn it off, which is how every result below was measured.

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
hf download turintech/gemma-4-E4B-it-Artemis-GGUF gemma-4-E4B-it-Artemis-Q4_0.gguf --local-dir .
llama-server -m gemma-4-E4B-it-Artemis-Q4_0.gguf -np 1 --cache-ram 0 --port 8080 -c 8192 --jinja
```

The same command runs the other two files; `-m` loads no projector. On an Apple M3 Max (36 GB) with llama.cpp Metal
(b11617) the Q4_0 file loaded and answered at about 45 tokens per second, with this command before
`-np 1 --cache-ram 0` were added.

Images: the vision projector is a separate file, converted from the original weights; `mmproj-F16.gguf` is the same
projector in F16. Send the image as a data URL in an `image_url` part of the user message. On 20 chart questions the
Q4_0 file with the BF16 projector got 9 right (8 with the F16 one), against 8 for Unsloth's UD-Q4_K_XL with Unsloth's
projector ([results page](RESULTS.md), Image questions). The projector also holds Gemma's audio encoder, which was not
tested.

```bash
hf download turintech/gemma-4-E4B-it-Artemis-GGUF mmproj-BF16.gguf --local-dir .
llama-server -m gemma-4-E4B-it-Artemis-Q4_0.gguf --mmproj mmproj-BF16.gguf --port 8080 -c 8192 --jinja
```

Faster generation: `mtp-gemma-4-E4B-it-Artemis.gguf` is Google's drafter for this model
([gemma-4-E4B-it-qat-q4_0-unquantized-assistant](https://huggingface.co/google/gemma-4-E4B-it-qat-q4_0-unquantized-assistant),
revision `27f8d20`), converted to GGUF and quantized to Q4_0. It drafts the next tokens for the main file to check and
does not run on its own. With `--spec-type draft-mtp`, `-hf` downloads it as well; the same file is in the `MTP/`
folder as `MTP/mtp-gemma-4-E4B-it-Artemis-Q4_0.gguf`.

```bash
llama-server -hf turintech/gemma-4-E4B-it-Artemis-GGUF:Q4_0 --spec-type draft-mtp --port 8080 -c 8192 --jinja
```

```bash
hf download turintech/gemma-4-E4B-it-Artemis-GGUF mtp-gemma-4-E4B-it-Artemis.gguf --local-dir .
llama-server -m gemma-4-E4B-it-Artemis-Q4_0.gguf -md mtp-gemma-4-E4B-it-Artemis.gguf --spec-type draft-mtp --port 8080 -c 8192 --jinja
```

On an RTX 5090 it raised generation from 278.9 to 490.1 tokens per second on 30 fixed prompts ([results
page](RESULTS.md), MTP). Greedy replies are not always word for word the same with it on: all 10 tool-call replies
matched, and 1 of the 20 chat and code replies did. `--mmproj` and `-md` can be combined.

Ollama: the package `turintech/gemma-4-e4b-it-artemis` holds the main files only, with the Gemma 4 renderer and parser.
The Files table gives a tag for each file; `latest` is the Q4_0 file, and the size tags of the first card (`4.2gb`,
`3.8gb` and `3.6gb`) still point at the Q4_0, IQ3_M and Q3_K_M files. Each tag holds the same file, with the same
sha256, as this repository. For images, Ollama 0.40.11 or newer can pull from Hugging Face, which brings the
repository's projector along:

```bash
ollama run hf.co/turintech/gemma-4-E4B-it-Artemis-GGUF:Q4_0
```

With Ollama 0.40.11 on 26 October 2026, the same kind of pull from Unsloth's repository of this checkpoint
(`hf.co/unsloth/gemma-4-E4B-it-qat-GGUF:UD-Q4_K_XL`) brought its projector along and `ollama show` listed vision. A
local package of our Q4_0 file and `mmproj-F16.gguf` (two `FROM` lines, `PARAMETER num_ctx 8192`) listed vision,
answered 8 of the 20 chart questions and returned `get_weather` with Paris and celsius for a tool request. The
quality results on this card were measured with llama.cpp; importing a file into Ollama does not establish the same
results or compatibility with every Ollama version.

</details>

<!-- v2-results:start -->
## Results

![Tool calls right on 258 BFCL live_simple tasks for our three files, the original and four public files, with download sizes.](assets/comparison.png)

| File | Size | Tool calls (of 258) | GSM8K (of 250) | MMLU-Pro (of 280) | IFEval (of 539) |
| --- | --- | --- | --- | --- | --- |
| [**TurinTech Q4_0**](https://huggingface.co/turintech/gemma-4-E4B-it-Artemis-GGUF/resolve/main/gemma-4-E4B-it-Artemis-Q4_0.gguf) | 4.22 GB | 194 | 236 | 97 | 449 |
| [**TurinTech IQ3_M**](https://huggingface.co/turintech/gemma-4-E4B-it-Artemis-GGUF/resolve/main/gemma-4-E4B-it-Artemis-IQ3_M.gguf) | 3.84 GB | 194 | 237 | 98 | 444 |
| [**TurinTech Q3_K_M**](https://huggingface.co/turintech/gemma-4-E4B-it-Artemis-GGUF/resolve/main/gemma-4-E4B-it-Artemis-Q3_K_M.gguf) | 3.56 GB | 192 | **239** | 97 | 441 |
| Unsloth UD-Q4_K_XL | 4.22 GB | 191 | 234 | 96 | 443 |
| Google Q4_0 | 5.15 GB | 193 | 227 | 97 | **456** |
| bartowski Q4_K_M | 5.41 GB | 196 | 236 | **99** | 452 |
| mradermacher i1-IQ3_XXS | 3.98 GB | **197** | 229 | 75 | 433 |
| BF16 original | 14.94 GB | 192 | 235 | 97 | 450 |

The records of how the files were chosen do not mention these item sets, except that 5 of the 250 GSM8K problems, 5 of the 280 MMLU-Pro questions and 16 of the 539 IFEval prompts are in the task sample used when the files were chosen ([How it was tested](#how-it-was-tested)); bold marks the best in each task column. After a Bonferroni correction for 24 exact two-sided McNemar tests named before the November run, no test separated our Q4_0 from the original, Google's Q4_0, Unsloth's UD-Q4_K_XL or bartowski's Q4_K_M, or our IQ3_M and Q3_K_M from the original. The closest case is GSM8K against Google's Q4_0 (236 against 227, p 0.022 before the correction, 0.54 after); on the core suite's GSM8K items, outside the planned tests, the same pair went the other way (226 against 231). mradermacher's i1-IQ3_XXS is in none of the planned tests: it got the most tool calls (197) and the fewest MMLU-Pro questions (75). bartowski's Q4_K_M is made from google/gemma-4-E4B-it rather than the QAT checkpoint, so its tasks compare fairly and its closeness to this original does not. MMLU-Pro allowed 8 output tokens for the answer letter; a reply that began working the problem instead was cut off and counts as wrong, 91 times for our Q4_0 and 92 for the original. The IFEval column comes from the October core suite, on another Ryzen 9 5900X ([How it was tested](#how-it-was-tested)). [Full results, memory and method](RESULTS.md).
<!-- v2-results:end -->

<!-- v2-files:start -->
## Files

| File | Size | Peak CPU memory | Use it for |
| --- | --- | --- | --- |
| [`gemma-4-E4B-it-Artemis-Q4_0.gguf`](https://huggingface.co/turintech/gemma-4-E4B-it-Artemis-GGUF/resolve/main/gemma-4-E4B-it-Artemis-Q4_0.gguf) | 4.22 GB | 6.8 GiB | Default: closest to the original among our files, Ollama tag `q4_0` (latest) |
| [`gemma-4-E4B-it-Artemis-IQ3_M.gguf`](https://huggingface.co/turintech/gemma-4-E4B-it-Artemis-GGUF/resolve/main/gemma-4-E4B-it-Artemis-IQ3_M.gguf) | 3.84 GB | 6.4 GiB | Smaller: under 4 GB, Ollama tag `iq3_m` |
| [`gemma-4-E4B-it-Artemis-Q3_K_M.gguf`](https://huggingface.co/turintech/gemma-4-E4B-it-Artemis-GGUF/resolve/main/gemma-4-E4B-it-Artemis-Q3_K_M.gguf) | 3.56 GB | 6.2 GiB | Smallest, Ollama tag `q3_k_m` |
| [`mmproj-BF16.gguf`](https://huggingface.co/turintech/gemma-4-E4B-it-Artemis-GGUF/resolve/main/mmproj-BF16.gguf) | 992 MB |  | Image input, with `--mmproj` |
| [`mmproj-F16.gguf`](https://huggingface.co/turintech/gemma-4-E4B-it-Artemis-GGUF/resolve/main/mmproj-F16.gguf) | 990 MB |  | Image input, with `--mmproj` |
| [`MTP/mtp-gemma-4-E4B-it-Artemis-Q4_0.gguf`](https://huggingface.co/turintech/gemma-4-E4B-it-Artemis-GGUF/resolve/main/MTP/mtp-gemma-4-E4B-it-Artemis-Q4_0.gguf) | 77 MB |  | Faster generation (MTP companion) |
| [`mtp-gemma-4-E4B-it-Artemis.gguf`](https://huggingface.co/turintech/gemma-4-E4B-it-Artemis-GGUF/resolve/main/mtp-gemma-4-E4B-it-Artemis.gguf) | 77 MB |  | Faster generation (MTP companion) |

The vision projector and the MTP drafter are optional. The drafter is there twice, in `MTP/` and at the top level, where `-hf` finds it. The LM Studio entry holds the three model files, without the projector or the drafter. Peak CPU memory measured on AMD Ryzen 9 5900X, CPU only, 12 threads, llama.cpp b11617 CPU build (g++ 12.3.0), -c 8192 -np 1 --cache-ram 0 --jinja (one slot, prompt cache off), the first 25 items of each core task, 23 October 2026; the peak counts the parts of the memory-mapped model file that were read. Without --cache-ram 0, llama-server's default 8 GiB prompt cache made memory grow to 15.1 GiB over the BFCL, GSM8K and MMLU-Pro runs. Without a tag, `-hf` and `hf.co` fetch `gemma-4-E4B-it-Artemis-IQ3_M.gguf`, not the default file, so always add the tag.
<!-- v2-files:end -->

<!-- v2-pick:start -->
## Pick this model

- **Good for** chat, tool calls and maths with thinking off on a CPU, in a 4.22 GB download that peaked at 6.8 GiB of memory with the Run it command's settings; image input through the projector was checked on a GPU.
- **Pick another file** when a smaller download matters: our IQ3_M (3.84 GB) and Q3_K_M (3.56 GB) got 194 and 192 of 258 tool calls and 444 and 441 of 539 IFEval prompts, and no corrected test separated either from the original; the planned tests did not compare them with our Q4_0. Q3_K_M's longer answers drift from the original sooner: on the run the first card was published with, 65.2% of its first 32 greedy tokens matched the original's, against 85.6% for IQ3_M and 93.9% for our Q4_0. At the same size, Unsloth's UD-Q4_K_XL, with the same tensor layout as our Q4_0 and 64 bytes larger, is as close to the original (KL .0011 and .0010 against our .0012 and .0008 on WikiText-2 and chat), and no corrected test separated the two. If 5.15 GB fits, Google's own Q4_0 followed the most IFEval prompts, 456 against our 449, a gap the corrected tests did not separate, and is further from the original by KL (.0374 against .0012 on WikiText-2).
<!-- v2-pick:end -->

## How it was made

Built with [Artemis](https://www.turintech.ai/product/overview), TurinTech's optimisation platform, from Google's
quantisation-aware (QAT) checkpoint
[google/gemma-4-E4B-it-qat-q4_0-unquantized](https://huggingface.co/google/gemma-4-E4B-it-qat-q4_0-unquantized)
(revision `476025a`), which Google trained to hold up well at low precision. The Q4_0 file is a plain Q4_0 conversion:
every weight tensor is Q4_0, the same per-tensor layout as Unsloth's UD-Q4_K_XL of this checkpoint. The two smaller
files mix Google's Q4_0 tensors with lower-precision types, so their labels are size classes, the smallest standard
llama.cpp quant whose typical bits per weight are at least the file's: Q4_0 averages 4.50 bits per weight, IQ3_M 4.10
and Q3_K_M 3.79 ([results page](RESULTS.md), File names). The `general.file_type` field inside every file reads Q4_0,
and stock llama.cpp, Ollama and LM Studio run them. The vision and audio input layers are converted to the separate
projector files without other changes, and Google's drafter model is converted to the MTP file and quantized to Q4_0.

## How it was tested

Every file in the Results table ran on an AMD Ryzen 9 5900X, CPU only, with llama.cpp b11617 built with g++ 12.3.0,
each file's own chat template, greedy decoding and thinking off. Two machines of that model ran them: the IFEval column
comes from the core suite of 20 to 23 October on the first, and the GSM8K, MMLU-Pro and tool-call columns from 2 and 3
November on the second, with a build of the same source made with the same compiler; every file in a column ran on the
same machine. Before the November run, that build re-ran the first 20 items of each core task with our Q4_0 file and
matched all 80 October replies in their recorded endings, verdicts and completion-token counts. [The first
card](https://huggingface.co/turintech/gemma-4-E4B-it-Artemis-GGUF/blob/31d9aa277c62a7036cde4e9aaa3c2d330e7775cf/README.md)
records that 20 fixed documents and a 310-item task sample from seven task sets were used when the files were chosen.
The Results table uses other item sets: GSM8K test items 1069 to 1318, a new MMLU-Pro sample, BFCL live_simple and
IFEval. Those records do not mention them, except that 5 of the GSM8K problems, 5 of the MMLU-Pro questions and 16 of
the IFEval prompts are in the 310-item sample (reported, not removed), so they neither show nor rule out a part for the
rest in the choice. IFEval is scored on 539 of its 541 prompts because two ask for a count of a punctuation mark that
the upstream checker scores at random. The [results page](RESULTS.md) has the method, the full tables, the core suite
(closeness on two texts, 400 tool calls, GSM8K, MMLU-Pro, IFEval and memory with and without the prompt cache), the
run the first card was published with, a closeness check on an RTX 5090, and the image, MTP and GPU memory checks of
the companion files.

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

AMD Ryzen 9 5900X, 20 and 21 October 2026 (the core suite).

- Reference: BF16 GGUF conversion of google/gemma-4-E4B-it-qat-q4_0-unquantized revision 476025a01dbf99361c062bbeca3d6a76bb4c4566 (text only, 666 tensors, 14,942,972,256 bytes), converted with llama.cpp b11617, SHA-256 b265591a2c35167d9d9a7e8e4480f386a67f09d18f19601473f86d9f6c6b62ce
- Text `wiki`: WikiText-2 test; dataset: Salesforce/wikitext at `b08601e04326c79dfdd32d625aee71d232d685c3`; config: wikitext-2-raw-v1; split: test; chunks: 60; context (tokens): 512; text SHA-256: bbf94c53a05abe9ee670d3b6343608095822c85e26de37c70b24fc571964574a
- Text `chat`: OpenAssistant validation conversations (English threads as User/Assistant text); dataset: OpenAssistant/oasst1 at `fdf72ae0827c1cda404aff25b6603abec9e3399b`; split: validation; chunks: 60; context (tokens): 512; text SHA-256: 0a3499a7eaead8f4a40655a868e7faee1ee664e258d09a77cd8f3d97216fc8b7
- Tool: `llama-perplexity --kl-divergence` against the reference's saved log-probabilities, chunks of 512 tokens; Mean KLD and Same top p are llama.cpp's own summary lines
- llama.cpp build: b11617 (commit 14310190cd0a0c831fe949ac8cbedd8abdc90695), built with g++ 12.3.0
- Command: `llama-perplexity -m <file.gguf> -f <text> --kl-divergence-base <reference-text.kld> --kl-divergence -c 512 --chunks 60 -t 12 -ngl 0`; the reference logs were written with the same command without `--kl-divergence`. Reconstructed from the committed copy of our scoring script, not from a record of the exact run
- Hardware: AMD Ryzen 9 5900X, CPU only, 12 threads
- Settings: CPU only; the KL command sets no flash attention or KV cache flags, so llama-perplexity's defaults applied (the flash attention and F16 KV settings on the card are for the task runs)
- KL unit: nats (natural log)
- Measured by: TurinTech downloaded the Google, Unsloth, mradermacher and bartowski files at the revisions below, checked each by SHA-256 and measured every file in this table with the same reference, binary and machine. bartowski's file is made from google/gemma-4-E4B-it, not from the QAT checkpoint, so its values are against a reference it was not made from
- Selection: the records of how the files were chosen name 20 fixed chat and multilingual documents as the closeness tier (the October 9950X protocol below) and do not say whether the files were ranked on these two texts
- Source, on the results page: the table columns "KL wiki / chat", "Same next token, wiki / chat"
- Notes: the task results of the same run are on the results page
- Comparison files: Google: `google/gemma-4-E4B-it-qat-q4_0-gguf` at `4b4a2c1d584b`, `gemma-4-E4B_q4_0-it.gguf`, SHA-256 676c35070db6dbe52f93e9c864ee0fba4eddea94b9c875d9cb10daff453fbaee; Unsloth: `unsloth/gemma-4-E4B-it-qat-GGUF` at `8c5a9e4fd548`, `gemma-4-E4B-it-qat-UD-Q4_K_XL.gguf`, SHA-256 df0fd4ee07072c607c29a0a1cb4f98918426cca12f45a2776bdd6ee6d09a4de3; mradermacher: `mradermacher/gemma-4-E4B-it-qat-q4_0-unquantized-i1-GGUF` at `4dd100a2890e`, `gemma-4-E4B-it-qat-q4_0-unquantized.i1-IQ3_XXS.gguf`, SHA-256 b7c786331e582c99b1859dc70a656d6cbb605affb45a47c0f9e602a820c46779; bartowski: `bartowski/google_gemma-4-E4B-it-GGUF` at `029e941`, `google_gemma-4-E4B-it-Q4_K_M.gguf`, SHA-256 d35a3aa7a6d47de237fd488bb6f7f3efd62908d828f85a63da0ee93acdbefe9f

Protocol `ryzen5900x-2026-10-20`, text `wiki` (WikiText-2 test):

| File | Repository | Measured by | Size (GB) | Size (bytes) | Mean KLD (nats) | Same top p (top-1 agreement, %) |
| --- | --- | --- | --- | --- | --- | --- |
| `gemma-4-E4B-it-qat-bf16.gguf` | `google/gemma-4-E4B-it-qat-q4_0-unquantized` at `476025a01dbf` | reference | 14.94 | 14942972256 | reference | reference |
| `gemma-4-E4B-it-Artemis-Q4_0.gguf` | `turintech/gemma-4-E4B-it-Artemis-GGUF` at `f9c98a7` | TurinTech | 4.22 | 4215695712 | 0.0012 | 98.3 |
| `gemma-4-E4B-it-Artemis-IQ3_M.gguf` | `turintech/gemma-4-E4B-it-Artemis-GGUF` at `f9c98a7` | TurinTech | 3.84 | 3841354080 | 0.0072 | 96.2 |
| `gemma-4-E4B-it-Artemis-Q3_K_M.gguf` | `turintech/gemma-4-E4B-it-Artemis-GGUF` at `f9c98a7` | TurinTech | 3.56 | 3555092832 | 0.0235 | 93.7 |
| `gemma-4-E4B_q4_0-it.gguf` | `google/gemma-4-E4B-it-qat-q4_0-gguf` at `4b4a2c1d584b` | TurinTech | 5.15 | 5154941280 | 0.0374 | 90.9 |
| `gemma-4-E4B-it-qat-UD-Q4_K_XL.gguf` | `unsloth/gemma-4-E4B-it-qat-GGUF` at `8c5a9e4fd548` | TurinTech | 4.22 | 4215695776 | 0.0011 | 98.4 |
| `gemma-4-E4B-it-qat-q4_0-unquantized.i1-IQ3_XXS.gguf` | `mradermacher/gemma-4-E4B-it-qat-q4_0-unquantized-i1-GGUF` at `4dd100a2890e` | TurinTech | 3.98 | 3982841344 | 0.3712 | 73.0 |
| `google_gemma-4-E4B-it-Q4_K_M.gguf` | `bartowski/google_gemma-4-E4B-it-GGUF` at `029e941` | TurinTech | 5.41 | 5405170144 | 0.3209 | 80.5 |

Protocol `ryzen5900x-2026-10-20`, text `chat` (OpenAssistant validation conversations (English threads as User/Assistant text)):

| File | Repository | Measured by | Size (GB) | Size (bytes) | Mean KLD (nats) | Same top p (top-1 agreement, %) |
| --- | --- | --- | --- | --- | --- | --- |
| `gemma-4-E4B-it-qat-bf16.gguf` | `google/gemma-4-E4B-it-qat-q4_0-unquantized` at `476025a01dbf` | reference | 14.94 | 14942972256 | reference | reference |
| `gemma-4-E4B-it-Artemis-Q4_0.gguf` | `turintech/gemma-4-E4B-it-Artemis-GGUF` at `f9c98a7` | TurinTech | 4.22 | 4215695712 | 0.0008 | 99.0 |
| `gemma-4-E4B-it-Artemis-IQ3_M.gguf` | `turintech/gemma-4-E4B-it-Artemis-GGUF` at `f9c98a7` | TurinTech | 3.84 | 3841354080 | 0.0050 | 97.5 |
| `gemma-4-E4B-it-Artemis-Q3_K_M.gguf` | `turintech/gemma-4-E4B-it-Artemis-GGUF` at `f9c98a7` | TurinTech | 3.56 | 3555092832 | 0.0147 | 95.6 |
| `gemma-4-E4B_q4_0-it.gguf` | `google/gemma-4-E4B-it-qat-q4_0-gguf` at `4b4a2c1d584b` | TurinTech | 5.15 | 5154941280 | 0.0256 | 93.2 |
| `gemma-4-E4B-it-qat-UD-Q4_K_XL.gguf` | `unsloth/gemma-4-E4B-it-qat-GGUF` at `8c5a9e4fd548` | TurinTech | 4.22 | 4215695776 | 0.0010 | 99.0 |
| `gemma-4-E4B-it-qat-q4_0-unquantized.i1-IQ3_XXS.gguf` | `mradermacher/gemma-4-E4B-it-qat-q4_0-unquantized-i1-GGUF` at `4dd100a2890e` | TurinTech | 3.98 | 3982841344 | 0.2701 | 79.0 |
| `google_gemma-4-E4B-it-Q4_K_M.gguf` | `bartowski/google_gemma-4-E4B-it-GGUF` at `029e941` | TurinTech | 5.41 | 5405170144 | 0.2317 | 84.9 |

### Protocol `ryzen9950x-2026-10`

AMD Ryzen 9 9950X, October 2026 (the run the first card was published with).

- Reference: BF16 GGUF conversion of google/gemma-4-E4B-it-qat-q4_0-unquantized revision 476025a01dbf99361c062bbeca3d6a76bb4c4566 (text weights, 665 tensors), converted with llama.cpp commit 0504396, SHA-256 d50eefab3cd3c83bdb0782b7eb8c2485889b41d854830be1639deafc1c4da849
- Text `fixed`: 20 fixed documents, 10 chat and 10 multilingual (quality pack v1, fuller tier); dataset: HuggingFaceH4/ultrachat_200k (test_sft) and CohereForAI/aya_dataset (test); split: test_sft (chat), test (multilingual); chunks: 20 documents, last 32 positions of each; context (tokens): up to 8192 (each document after its own preceding text); scored tokens: 640
- Tool: our quality-pack script, which reads llama.cpp logits through its C API: for each of 20 fixed documents it scores the last 32 next-token distributions after the document's own preceding text. Mean KLD is the mean over these 640 positions of KL(reference || file) over the full vocabulary, natural log, with the reference log-probabilities stored as 32-bit floats; Same top p is the share of positions where the file and the reference pick the same most likely token
- llama.cpp build: commit 0504396140d1c882f5f6ee34466a42db7ae90114
- Command: `run.py --config <quality config> --candidate <file.gguf> --same-checkpoint --runtime-json <runtime> --tiers fuller --metrics-output <out.json>` (our quality-pack script; it is not published)
- Hardware: AMD Ryzen 9 9950X, CPU only
- Settings: CPU only, 8 threads pinned to CPUs 0 to 7, batch 512, micro-batch 128 for the files and 512 for the reference, F16 K and V cache, flash attention on, thinking off; every file gets the reference's prompt token ids, chat template and end-of-generation ids
- KL unit: nats (natural log)
- Measured by: TurinTech measured every file in this table on the same machine against the same reference. Our IQ3_M and Q3_K_M were measured on builds with the same byte count but a different SHA-256 from the published files (header metadata was rewritten when they were named); our Q4_0 was measured on the published bytes
- Selection: this text tier is the screening tier the files were chosen on, so it favours them
- Source, on the results page: the table columns "KL", "Same next token"
- Notes: the results page's row for six mradermacher files (i1-IQ1_S to i1-IQ2_M) gives ranges, not one value per file, so it is not repeated here; the first card said Unsloth's UD-Q2_K_XL may come from a different source checkpoint (not like for like)
- Comparison files: Unsloth: `unsloth/gemma-4-E4B-it-qat-GGUF` at `8c5a9e4fd548`, `gemma-4-E4B-it-qat-UD-Q4_K_XL.gguf`, SHA-256 df0fd4ee07072c607c29a0a1cb4f98918426cca12f45a2776bdd6ee6d09a4de3; TheStageAI: `TheStageAI/gemma-4-E4B-it-qat-GGUF` at `5639e0ec22dc`, `gemma-4-E4B-it-qat-GGUF-M.gguf`, SHA-256 9e43874d0898af032b7f89dd1b9510d3bbbcbd2933c1fed54ce7754b74b1070b; mradermacher: `mradermacher/gemma-4-E4B-it-qat-q4_0-unquantized-i1-GGUF` at `4dd100a2890e`, `gemma-4-E4B-it-qat-q4_0-unquantized.i1-IQ3_XXS.gguf`, SHA-256 b7c786331e582c99b1859dc70a656d6cbb605affb45a47c0f9e602a820c46779; Unsloth: `unsloth/gemma-4-E4B-it-qat-GGUF` at `8c5a9e4fd548`, `gemma-4-E4B-it-qat-UD-Q2_K_XL.gguf`, SHA-256 79dde517866cfbb5c00230b530de17910fc7fc78f8827554d0e14281ce5faf03

Protocol `ryzen9950x-2026-10`, text `fixed` (20 fixed documents, 10 chat and 10 multilingual (quality pack v1, fuller tier)):

| File | Repository | Measured by | Size (GB) | Size (bytes) | Mean KLD (nats) | Same top p (top-1 agreement, %) |
| --- | --- | --- | --- | --- | --- | --- |
| BF16 GGUF of google/gemma-4-E4B-it-qat-q4_0-unquantized | `google/gemma-4-E4B-it-qat-q4_0-unquantized` at `476025a01dbf` | reference | 14.9 | n/a | reference | reference |
| `gemma-4-E4B-it-qat-UD-Q4_K_XL.gguf` | `unsloth/gemma-4-E4B-it-qat-GGUF` at `8c5a9e4fd548` | TurinTech | 4.22 | 4215695776 | 0.0014 | 98.8 |
| `gemma-4-E4B-it-Artemis-Q4_0.gguf` | `turintech/gemma-4-E4B-it-Artemis-GGUF` | TurinTech | 4.22 | 4215695712 | 0.0014 | 98.4 |
| `gemma-4-E4B-it-qat-GGUF-M.gguf` | `TheStageAI/gemma-4-E4B-it-qat-GGUF` at `5639e0ec22dc` | TurinTech | 4.03 | 4030404224 | 0.140 | 83.6 |
| `gemma-4-E4B-it-qat-q4_0-unquantized.i1-IQ3_XXS.gguf` | `mradermacher/gemma-4-E4B-it-qat-q4_0-unquantized-i1-GGUF` at `4dd100a2890e` | TurinTech | 3.98 | 3982841344 | 0.354 | 73.1 |
| `gemma-4-E4B-it-Artemis-IQ3_M.gguf` | `turintech/gemma-4-E4B-it-Artemis-GGUF` | TurinTech | 3.84 | 3841354080 | 0.017 | 94.7 |
| `gemma-4-E4B-it-Artemis-Q3_K_M.gguf` | `turintech/gemma-4-E4B-it-Artemis-GGUF` | TurinTech | 3.56 | 3555092832 | 0.038 | 93.6 |
| `gemma-4-E4B-it-qat-UD-Q2_K_XL.gguf` | `unsloth/gemma-4-E4B-it-qat-GGUF` at `8c5a9e4fd548` | TurinTech | 3.22 | 3219532192 | 1.05 | 59.1 |

### Protocol `rtx5090-2026-10-12`

One NVIDIA RTX 5090, llama.cpp v0.6.0, 12 October 2026.

- Reference: BF16 conversion of google/gemma-4-E4B-it-qat-q4_0-unquantized revision 476025a0 made with llama.cpp v0.6.0
- Text `wiki`: WikiText-2 test, first 100 chunks; dataset: Salesforce/wikitext; config: wikitext-2-raw-v1; split: test; chunks: 100; context (tokens): 512
- Tool: `llama-perplexity --kl-divergence` against the reference's saved log-probabilities, chunks of 512 tokens; Mean KLD and Same top p are llama.cpp's own summary lines; the first 100 chunks of the text
- llama.cpp build: v0.6.0 (commit d812350), default CUDA build
- Hardware: one NVIDIA RTX 5090, all layers on the GPU
- Settings: all layers on the GPU
- KL unit: nats (natural log)
- Measured by: TurinTech measured every file in this table in one run against the same reference
- Selection: a different text from the other tables, so compare rows within this table only
- Source, on the results page: the table columns "KL to the original", "Same next token"
- Comparison files: Unsloth: `unsloth/gemma-4-E4B-it-qat-GGUF` at `8c5a9e4fd548`, `gemma-4-E4B-it-qat-UD-Q4_K_XL.gguf`, SHA-256 df0fd4ee07072c607c29a0a1cb4f98918426cca12f45a2776bdd6ee6d09a4de3; mradermacher: `mradermacher/gemma-4-E4B-it-qat-q4_0-unquantized-i1-GGUF` at `4dd100a2890e`, `gemma-4-E4B-it-qat-q4_0-unquantized.i1-IQ3_XXS.gguf`, SHA-256 b7c786331e582c99b1859dc70a656d6cbb605affb45a47c0f9e602a820c46779

Protocol `rtx5090-2026-10-12`, text `wiki` (WikiText-2 test, first 100 chunks):

| File | Repository | Measured by | Size (GB) | Size (bytes) | Mean KLD (nats) | Same top p (top-1 agreement, %) |
| --- | --- | --- | --- | --- | --- | --- |
| BF16 GGUF of google/gemma-4-E4B-it-qat-q4_0-unquantized | `google/gemma-4-E4B-it-qat-q4_0-unquantized` at `476025a0` | reference | n/a | n/a | reference | reference |
| `gemma-4-E4B-it-qat-UD-Q4_K_XL.gguf` | `unsloth/gemma-4-E4B-it-qat-GGUF` at `8c5a9e4fd548` | TurinTech | 4.22 | 4215695776 | 0.0013 | 98.6 |
| `gemma-4-E4B-it-Artemis-Q4_0.gguf` | `turintech/gemma-4-E4B-it-Artemis-GGUF` | TurinTech | 4.22 | 4215695712 | 0.0012 | 98.5 |
| `gemma-4-E4B-it-qat-q4_0-unquantized.i1-IQ3_XXS.gguf` | `mradermacher/gemma-4-E4B-it-qat-q4_0-unquantized-i1-GGUF` at `4dd100a2890e` | TurinTech | 3.98 | 3982841344 | 0.365 | 73.4 |
| `gemma-4-E4B-it-Artemis-IQ3_M.gguf` | `turintech/gemma-4-E4B-it-Artemis-GGUF` | TurinTech | 3.84 | 3841354080 | 0.0072 | 96.5 |
| `gemma-4-E4B-it-Artemis-Q3_K_M.gguf` | `turintech/gemma-4-E4B-it-Artemis-GGUF` | TurinTech | 3.56 | 3555092832 | 0.022 | 93.6 |

</details>
<!-- closeness:end -->

<!-- v2-checksums:start -->
<details>
<summary>File checksums</summary>

| File | Bytes | sha256 |
| --- | --- | --- |
| `gemma-4-E4B-it-Artemis-Q4_0.gguf` | 4,215,695,712 | `1d23b7340a5828d12c50ee60a9fd0662c6cf23117d4cd4f6a7e3ec1bfb503260` |
| `gemma-4-E4B-it-Artemis-IQ3_M.gguf` | 3,841,354,080 | `7d19112172d02bfe3edd711627bb988330e3fea8714c77362e2b77ae1634ac39` |
| `gemma-4-E4B-it-Artemis-Q3_K_M.gguf` | 3,555,092,832 | `182f4a4f29461620f7404b9eb25a03bd7fe9f91de49718662c9146c01c9d3547` |
| `mmproj-BF16.gguf` | 991,552,192 | `e73e2d8fd14b45b184620fc90cb2b9ed2783d7a37f8afdcacf93439670496920` |
| `mmproj-F16.gguf` | 990,372,544 | `b2abc3148c97f6d0ad820cef6b37db8cd1477eccb949f5722a8976c2f942c135` |
| `MTP/mtp-gemma-4-E4B-it-Artemis-Q4_0.gguf` | 76,979,616 | `2f0856e0eb45c4bcc50a907fb9823ac4944f8a743224b46e1873896aab602f61` |
| `mtp-gemma-4-E4B-it-Artemis.gguf` | 76,979,616 | `2f0856e0eb45c4bcc50a907fb9823ac4944f8a743224b46e1873896aab602f61` |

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
