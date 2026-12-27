---
license: apache-2.0
tags:
- speculative-decoding
- looped-language-models
---

# Floodgates drafters

The trained drafters of [Looped Models are Fast Multi-Token Predictors](https://arxiv.org/abs/2611.33896). Each folder holds `drafter.pt` (the low-rank adapters and the mask embedding) and `args.json` (the training arguments). Use them
with the code of the [GitHub repository](https://github.com/MisakiTaro0414/floodgates):

```bash
bash scripts/download_checkpoints.sh                                   # all seven into runs/<name>/
RUN=runs/floodgates-Ouro-1.4B TASK=gsm8k bash scripts/bench_greedy.sh
```

| Drafter | Base model |
|:---|:---|
| `floodgates-Ouro-1.4B` | [ByteDance/Ouro-1.4B](https://huggingface.co/ByteDance/Ouro-1.4B) |
| `floodgates-Ouro-2.6B` | [ByteDance/Ouro-2.6B](https://huggingface.co/ByteDance/Ouro-2.6B) |
| `floodgates-Ouro-1.4B-Thinking` | [ByteDance/Ouro-1.4B-Thinking](https://huggingface.co/ByteDance/Ouro-1.4B-Thinking) |
| `floodgates-Ouro-2.6B-Thinking` | [ByteDance/Ouro-2.6B-Thinking](https://huggingface.co/ByteDance/Ouro-2.6B-Thinking) |
| `floodgates-Recurrent-Llama-3.2-train-recurrence-32` | [smcleish/Recurrent-Llama-3.2-train-recurrence-32](https://huggingface.co/smcleish/Recurrent-Llama-3.2-train-recurrence-32) |
| `floodgates-Recurrent-TinyLlama-3T-train-recurrence-32` | [smcleish/Recurrent-TinyLlama-3T-train-recurrence-32](https://huggingface.co/smcleish/Recurrent-TinyLlama-3T-train-recurrence-32) |
| `floodgates-huginn-0125` | [tomg-group-umd/huginn-0125](https://huggingface.co/tomg-group-umd/huginn-0125) |

## Citation

```bibtex
@misc{suleymanzade2026loopedmodelsfastmultitoken,
  title={Looped Models are Fast Multi-Token Predictors},
  author={Ayhan Suleymanzade and Sean McLeish and Sehoon Kim and Jinwoo Kim and Antoine Bosselut},
  year={2026},
  eprint={2611.33896},
  archivePrefix={arXiv},
  primaryClass={cs.LG},
  url={https://arxiv.org/abs/2611.33896},
}
```
