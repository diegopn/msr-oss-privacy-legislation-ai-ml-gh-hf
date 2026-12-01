---
title: tiny-voca-arabic
emoji: 🗣️
colorFrom: green
colorTo: indigo
sdk: gradio
sdk_version: 6.30.0
app_file: app.py
python_version: "3.12"
models:
  - oddadmix/tiny-voca-arabic
  - n4ze3m/tiny-voca
tags:
  - text-to-speech
  - tts
  - arabic
  - msa
  - tiny-voca
  - onnx
datasets:
  - oddadmix/msa-duplex-assistant-tts
short_description: 4.5M-param Modern Standard Arabic TTS on CPU (ONNX)
---

# tiny-voca-arabic demo

Modern Standard Arabic text-to-speech with [oddadmix/tiny-voca-arabic](https://huggingface.co/oddadmix/tiny-voca-arabic),
a 4.5M-parameter model trained from scratch with the architecture and training code of
[tiny-voca](https://huggingface.co/n4ze3m/tiny-voca) by Muhammed Nazeem ([@n4ze3m](https://huggingface.co/n4ze3m)), Apache-2.0.
Runs on the Space CPU with ONNX Runtime: numbers to words, CATT diacritization, MSA phoneme rules, then synthesis.

`catt_tashkeel/` is vendored from [CATT](https://github.com/abjadai/catt) (Apache-2.0) so the Space does not need
onnxruntime-gpu; its ONNX weights download on first start. The voice is synthetic.
