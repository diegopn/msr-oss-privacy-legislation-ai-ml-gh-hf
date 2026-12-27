---
base_model: convaiinnovations/laya-multilingual
base_model_relation: finetune
license: apache-2.0
language:
  - en
  - hi
  - ta
  - te
library_name: laya
tags:
  - address-resolution
  - typed-decisions
  - india
  - mmbert
---

# Serve Up Laya Multilingual — Nationwide v3

A fine-tune for resolving Indian residential localities from English, Hindi, Tamil, and Telugu intake conversations. Given the conversation and a shortlist from an external geographic lookup, it selects a candidate or returns a reason to defer, such as ambiguity, conflicting evidence, or a missing candidate.

## Training and evaluation

Nationwide v3 continued from Serve Up's address-v2 fine-tune of [Laya Multilingual](https://huggingface.co/convaiinnovations/laya-multilingual). The dataset contains 50,000 synthetic five-turn conversations split into 40,000 training, 5,000 validation, and 5,000 test scenarios, balanced across the four languages. District groups are disjoint across splits. Training used a 512-token context. This release contains epoch 1, selected on validation from two completed epochs.

| Held-out synthetic test metric | Address-v2 | Nationwide v3 |
| --- | ---: | ---: |
| Geographic choice accuracy | 59.50% | 99.44% |
| Accuracy across all typed decisions | 58.60% | 99.84% |
| Candidate accepted when a non-selection was expected | 1,051 / 2,500 | 1 / 2,500 |

The test contains 5,000 choice decisions and 20,000 additional binary decisions. Nationwide v3 choice counts were English 1,250/1,250, Hindi 1,249/1,250, Tamil 1,250/1,250, and Telugu 1,223/1,250. See [evaluation.json](evaluation.json) for the complete breakdown.

## Run inference

Install `laya==0.5.6` and `huggingface_hub`, and authenticate with a token that has access to this repository. The checkpoint uses the Laya Agent format.

```python
import json
from pathlib import Path

from huggingface_hub import snapshot_download
from laya import Agent

checkpoint = Path(snapshot_download("biomathcode/serveup-laya-nationwide-v3"))
agent = Agent(str(checkpoint), device="cpu")  # Use "cuda" on a CUDA host.
questions = json.loads((checkpoint / "questions.json").read_text(encoding="utf-8"))

state = {
    "language": "en",
    "conversation": [
        {"role": "user", "text": "I live in the town of Bodh Gaya."},
        {"role": "assistant", "text": "Which district and state?"},
        {"role": "user", "text": "Gaya district, Bihar."},
    ],
    "candidates": {
        "cand_0": "Bodh Gaya | town | Gaya | Bihar",
        "cand_1": "Rajgir | town | Nalanda | Bihar",
    },
}

answers = agent.predict(state, questions, max_len=512)["answers"]
print(answers["best_geographic_candidate"]["choice"])
```

Pass candidate descriptions with their administrative hierarchy. Treat non-selection labels and any candidate ID absent from the supplied shortlist as unresolved. This model accepts text and structured state in the workflow evaluated here. The repository provides artifacts for use in your own runtime.

## Limitations and provenance

Scores measure synthetic, district-held-out cases with supplied candidates. The scenarios share wording patterns, and the geographic source data mixes attested names with generated transliterations. These results do not establish live speech recognition accuracy, production address accuracy, or performance against Jev. Validate on representative inputs and review unresolved addresses before updating records. The model is intended for locality resolution and should not be used to determine eligibility for government services.

The geographic catalog combined the Local Government Directory, Indian Census and postal data, GeoNames, Wikidata, and OpenStreetMap. This repository distributes the checkpoint and aggregate evaluation. The weights modify the upstream Apache-2.0 Laya Multilingual checkpoint by ConvAI Innovations.
