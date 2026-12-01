---
title: Human-1M Exploration and Search
emoji: 🤖
colorFrom: green
colorTo: gray
sdk: static
app_file: index.html
fullWidth: true
header: mini
short_description: "Human-1M: 100K hours of sensorized human demonstrations"
datasets:
  - nvidia/PhysicalAI-Human-1M-100K
tags:
  - robotics
  - human-demonstrations
  - egocentric-video
---

<p><img src="assets/human1m_logo.png" width="460" alt="Human-1M — a hand with a globe in its palm"></p>

# Scaling Physical AI with Human Experience

<p><a href="https://huggingface.co/buckets/nvidia/human-1m-100k-oss/tree/release-staging"><img src="assets/access-dataset.svg" width="252" height="56" alt="Access the dataset"></a></p>

[![Human-1M: ego video, stereo reconstruction and retargeting](assets/carousel-preview.webp)](https://huggingface.co/spaces/nvidia/PhysicalAI-Human-1M-Explorer)

# 1M hours

### Human-1M collection

Human-1M is the largest and most diverse high-quality egocentric dataset which contains egocentric video, dense language annotations, head and hand motion focused on real world manipulation. Human-1M spans economically valuable work in the wild and in controlled studios, and powers NVIDIA's flagship Cosmos and GR00T models.

### 100,000-hour open-source subset

Ready for commercial and non-commercial use.

[Open dataset exploration and search](https://huggingface.co/spaces/nvidia/PhysicalAI-Human-1M-Explorer) · [View an episode](https://huggingface.co/spaces/nvidia/PhysicalAI-Human-1M-Explorer#hero-task)

## Human-1M, at a glance

3,405,573 episodes · 41,288 collectors · 81,557 scenes · 406,815 task clusters · 9 environment categories.

![Four capture configurations: monocular or stereo, with or without wrist cameras](figures/capture_release.svg)

![Environment distribution across nine categories](figures/environment_distribution.svg)

<details><summary>Episode duration</summary>

![Episode duration distribution](figures/episode_duration.svg)

</details>

![Task distribution in the 100K-hour open-source subset](figures/task_distribution.svg)

<!-- collection-standards -->
## View an episode

**Bundle flower stems** connects synchronized stereo and wrist video, a task annotation, six timed subtask actions, and a matching stereo reconstruction with head and hand tracks. Select an action to jump to its execution, then switch between stereo 3D reconstruction and robot retargeting at the same moment.

[![Bundle flower stems — video, stereo geometry, motion, and Task and subtask annotations](figures/card_episode_anatomy.png)](https://huggingface.co/spaces/nvidia/PhysicalAI-Human-1M-Explorer)

[Explore the dataset](https://huggingface.co/spaces/nvidia/PhysicalAI-Human-1M-Explorer)

## Explore human skills

### 3D task map

Explore the embedding space of task descriptions in the dataset. **sentence-transformers/all-MiniLM-L6-v2** embeddings and a three-dimensional UMAP projection place related descriptions near each other. Rotate, zoom, or select a point in the explorer.

[![3D task map: Task-description embeddings](figures/task_landscape_3d.png)](https://huggingface.co/spaces/nvidia/PhysicalAI-Human-1M-Explorer#semantic-map)

### Task clusters

Different task descriptions may have similar behaviors. Explore our novel task clustering algorithm that is policy aware.

The diversity viewer preserves recorded task IDs and their instruction variants. The matching framework compares **motion primitive, contact mode, object affordance, and goal/step structure**. Select a navigation family, then open an individual task cluster to inspect its demonstrations and language.

[![Diversity tool task clusters and their supplied instruction variants](figures/diversity_clusters.svg)](https://huggingface.co/spaces/nvidia/PhysicalAI-Human-1M-Explorer#diversity-view)

Browse **406,815 recorded task clusters**, plus **9,514 vendor-native groups**. Canonical names are available for **142,607** recorded IDs through the GR00T vendor diversity catalog. Vendor-native groups are separately identified.

Search in natural language, such as “washing dishes in the wild with stereo cameras.” Search uses local word ranking, action/object synonyms, and capture filters. Open a cluster to search all its instructions, see recorded time and collector/scene counts, and play available demonstrations.

The opening gallery presents **33 demonstrations** with synchronized ego video, hand tracks, stereo reconstruction, and robot retargeting. Select a demonstration to inspect its language annotation and motion.

The task explorer includes **15 clusters with video examples** and **2,367,647 instruction entries**.

[Explore both task viewers](https://huggingface.co/spaces/nvidia/PhysicalAI-Human-1M-Explorer)

### Videos

| Sew lace fabric | Repair a motorcycle brake | Fill dumpling wrappers | Polish a dental crown |
|---|---|---|---|
| [![Sew lace fabric](posters/demo_001_0b4a67b0_main.jpg)](https://huggingface.co/spaces/nvidia/PhysicalAI-Human-1M-Explorer?example=demo_001#data-wall) | [![Repair a motorcycle brake](posters/demo_002_9a4d09da_main.jpg)](https://huggingface.co/spaces/nvidia/PhysicalAI-Human-1M-Explorer?example=demo_002#data-wall) | [![Fill dumpling wrappers](posters/demo_003_706d83f1_main.jpg)](https://huggingface.co/spaces/nvidia/PhysicalAI-Human-1M-Explorer?example=demo_003#data-wall) | [![Polish a dental crown](posters/demo_004_c6d2b468_main.jpg)](https://huggingface.co/spaces/nvidia/PhysicalAI-Human-1M-Explorer?example=demo_004#data-wall) |
| In the wild · Stereo | In the wild · Stereo | In the wild · Stereo | In the wild · Stereo |

| Assemble a toy gear workshop | Organize a desktop charging station | Test components with a multimeter | Pack and seal shipping cartons |
|---|---|---|---|
| [![Assemble a toy gear workshop](posters/demo_005_0ee1132e_main.jpg)](https://huggingface.co/spaces/nvidia/PhysicalAI-Human-1M-Explorer?example=demo_005#data-wall) | [![Organize a desktop charging station](posters/demo_007_e81afb5d_main.jpg)](https://huggingface.co/spaces/nvidia/PhysicalAI-Human-1M-Explorer?example=demo_007#data-wall) | [![Test components with a multimeter](posters/demo_008_bfe1eaff_main.jpg)](https://huggingface.co/spaces/nvidia/PhysicalAI-Human-1M-Explorer?example=demo_008#data-wall) | [![Pack and seal shipping cartons](posters/demo_009_5db6c694_main.jpg)](https://huggingface.co/spaces/nvidia/PhysicalAI-Human-1M-Explorer?example=demo_009#data-wall) |
| Studio · Stereo · Wrist | Studio · Stereo · Wrist | Studio · Stereo · Wrist | In the wild · Stereo |

| Chop cabbage | Harvest tomatoes | Fasten a circuit board and connect wires | Bundle glass bottles with cord |
|---|---|---|---|
| [![Chop cabbage](posters/demo_011_4ebfc9e4_main.jpg)](https://huggingface.co/spaces/nvidia/PhysicalAI-Human-1M-Explorer?example=demo_011#data-wall) | [![Harvest tomatoes](posters/demo_012_10b79695_main.jpg)](https://huggingface.co/spaces/nvidia/PhysicalAI-Human-1M-Explorer?example=demo_012#data-wall) | [![Fasten a circuit board and connect wires](posters/demo_013_ea727f9c_main.jpg)](https://huggingface.co/spaces/nvidia/PhysicalAI-Human-1M-Explorer?example=demo_013#data-wall) | [![Bundle glass bottles with cord](posters/demo_016_c0283da6_main.jpg)](https://huggingface.co/spaces/nvidia/PhysicalAI-Human-1M-Explorer?example=demo_016#data-wall) |
| In the wild · Stereo | In the wild · Monocular | In the wild · Stereo · Wrist | In the wild · Stereo · Wrist |

| Shape and knead dough | Train and prune cucumber plants | Coat and label cheese wheels |
|---|---|---|
| [![Shape and knead dough](posters/demo_017_8877dcf8_main.jpg)](https://huggingface.co/spaces/nvidia/PhysicalAI-Human-1M-Explorer?example=demo_017#data-wall) | [![Train and prune cucumber plants](posters/demo_018_1b8cad25_main.jpg)](https://huggingface.co/spaces/nvidia/PhysicalAI-Human-1M-Explorer?example=demo_018#data-wall) | [![Coat and label cheese wheels](posters/demo_019_edb24dce_main.jpg)](https://huggingface.co/spaces/nvidia/PhysicalAI-Human-1M-Explorer?example=demo_019#data-wall) |
| In the wild · Monocular | In the wild · Monocular | In the wild · Monocular |

## Quality at every step

Useful training data needs accurate instructions, clear interactions, reliable motion, and varied experience. Human-1M combines human review and quantitative checks across four quality gates.

- **High quality dense annotation:** Task annotation captures the goal, major actions, and key objects. Subtask annotation provides contiguous, hand-specific 1–10-second actions. Human audits check accuracy, completeness, and temporal alignment.
- **High quality tasks:** proficient physical work, screened and trimmed idle time, at least 30 FPS / 480p, unaltered speed, and clear hands and objects. One or more hands must be visible for at least 95% of each episode.
- **High quality diversity:** our diversity tool checks task-level coverage; scene and collector IDs track people and locations; environment targets balance hours across nine categories.
- **High quality 3D tracking:** human review of 2D projections and 3D motion, with quantitative checks for bone-length consistency, smoothness, and stereo alignment. Masks and confidence identify usable estimates and failed tracking.

### Three tiers of diversity

**Task level:** Our diversity tool groups semantically similar task descriptions, measures task coverage, and flags excessive repetition.

**Scene and collector level:** Scene and collector IDs track coverage across people and collection locations, limiting concentration in a single scene or collector.

**Environment level:** Environment-level targets balance hours across nine categories, spanning controlled studios, households, and a range of workplaces.

### Quality gates in practice

**561K accepted task annotation hours · 461K gross rejected submission hours**

Production task annotation audit history · 25 delivery weeks

[![Production task annotation audit history across 25 delivery weeks: accepted hours reach 561K; gross rejected submission hours reach 461K.](figures/quality_acceptance_history.png?v=20261027interactive)](https://huggingface.co/spaces/nvidia/PhysicalAI-Human-1M-Explorer#quality)



[Full episode requirements](QUALITY_STANDARDS.md)

## Collection specs

**In the wild:** real homes and workplaces expose unfamiliar objects, clutter, different layouts, tools, and human strategies.

**Studio:** standardized workspaces support repeatable skills, targeted task collection, and controlled comparisons across people and sensor configurations. Studio collection includes standard tabletop tasks, curated skills, assembly, and the in-lab protocol. In-lab demonstrations require 100% hands in frame, no idle time, and robot-aligned demonstration speed.

![Collection taxonomy](assets/collection_taxonomy.png)

**Sensorization:** monocular or synchronized stereo head cameras, with optional wrist views. Motion data includes 6-DoF head-camera pose, 21 hand keypoints, masks and confidence, camera intrinsics and extrinsics, and rig, collector, scene, and environment identifiers.


<!-- /collection-standards -->

## Everyday index of real human work.

Browse Human-1M tasks under represented broad occupation groups in the [BLS Occupational Outlook Handbook](https://www.bls.gov/ooh/). Select a category to inspect related task groups, recorded time, language instructions, and available video examples.

Only categories with recorded time are shown. Associations require relevant actions and context; object names alone do not establish a work category. Ambiguous descriptions remain unassigned.

[Explore the human-work index](https://huggingface.co/spaces/nvidia/PhysicalAI-Human-1M-Explorer#human-work)

## Standardized LeRobot V3.0 format

Frame tables align motion and language with camera streams. Episode metadata supplies anonymous identifiers, calibration, and file intervals; dictionaries resolve indexed labels.

The release is organized by **vendor → batch → version**. Each `v0/shard_*/` directory contains a **LeRobot v3.0** dataset.

```text
release-staging/oss_100k_v1/
└── vendors/
    └── {vendor_id}/
        └── {batch_id}/
            ├── versions.json
            └── v0/
                └── shard_00/
                    ├── data/
                    │   └── chunk-000/file-000.parquet
                    ├── meta/
                    │   ├── info.json
                    │   ├── episodes/chunk-000/file-000.parquet
                    │   ├── tasks.parquet
                    │   ├── subtasks.parquet
                    │   ├── environments.parquet
                    │   └── scenes.parquet
                    └── videos/
                        └── observation.images.{camera}/
                            └── chunk-000/file-000.mp4
```

| Location | Fields |
|---|---|
| Frame tables | Frame index, timestamp, camera pose, hand positions/rotations, masks, confidence, and label indices. |
| Episode metadata | Anonymous vendor, episode, rig, collector and scene IDs; camera intrinsics/extrinsics; data/video intervals. |
| Label dictionaries | Task and subtask language, environment labels, and scene descriptions. |
| Video streams | Head views and optional wrist views, located through episode camera metadata. |

[Browse the field reference](SCHEMA.md) · [Machine-readable schema](data/schema.json)

Complete LeRobot packages are available in the [sample downloads](https://huggingface.co/datasets/nvidia/PhysicalAI-Human-1M-100K/tree/main/samples/downloads).

**Governing Terms:** This dataset is licensed under the Creative Commons Attribution 4.0 International License (CC BY 4.0) available at [https://creativecommons.org/licenses/by/4.0/legalcode](https://creativecommons.org/licenses/by/4.0/legalcode).
