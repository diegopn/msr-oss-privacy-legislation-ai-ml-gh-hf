# Project Blueprint

## Purpose and scope
This R research pipeline discovers and analyzes public discussions of privacy legislation and related concerns in open-source AI/ML projects. It preserves source evidence and prepares a reproducible dataset, analysis, and Quarto publication. A textual mention is evidence of discussion, not proof of legal compliance or violation.

## Pipeline structure
- main.R is the command-line entry point and composes the requested workflow.
- config/ stores collection and analysis settings.
- src/app/ coordinates commands; src/config/ validates settings; src/clients/ wraps platform APIs.
- src/selection/ and src/collection/ handle discovery, sampling, historical snapshots, and evidence capture.
- src/domain/ defines classification rules; src/data/ transforms collected records.
- src/analysis/ and src/reporting/ prepare statistics, tables, figures, and reports.
- src/storage/ manages durable artifacts; src/shared/ holds cross-module utilities.
- inputs/ keeps source and intermediate collection material; outputs/ stores derived results.
- site/ contains publication assets, while tests/ holds contract checks.

## Reproducibility and data boundaries
Keep raw responses, manifests, timestamps, and derived tables traceable to their collection run. Collection tokens belong in environment configuration and must not be committed. Sampling and classification rules are controlled by project configuration; preserve their provenance in reports.

## Interpretation limits
Search coverage depends on platform APIs and query terms. Classifications summarize textual evidence and require methodological validation; they do not determine legal status.
