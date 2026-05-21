# DYSTURB

This tool is a Dynamic Data-State Perturbation Tool. It uses a Java agent to dynamically perturb data-states during test execution to identify weak test assertions, missing tests, and brittle code. The entire process (discovery, targeted evaluation, and dashboard/database generation) is automated via a unified Python CLI.

## Architecture Overview

The tool is composed of three main components that work in tandem to perform perturbation analysis:

* **Java Agent (`agent/`)**: A ByteBuddy-powered agent responsible for bytecode manipulation. It injects perturbation probes into the target application at runtime, allowing for fine-grained state alteration during test execution.
    * **Build**: The agent is packaged using Maven:
      ```bash
      mvn clean package -f agent/pom.xml
      ```
* **Orchestration CLI (`cli/`)**: A Python-based suite that manages the execution lifecycle. It handles target project preparation, coordinates the agent's activity across multiple test runs, and aggregates raw data into meaningful reports.
    * **Execution**: The main entry point is `cli/main.py`:
      ```bash
      python cli/main.py <project_dir> <agent_jar> <target_package>
      ```
* **Analysis & Research (`research/`)**: Contains post-processing scripts, configuration templates, and the resulting evaluation databases. This module is used for deeper analysis of the perturbation outcomes and long-term data storage.

## Core Concepts

### Perturbation Pipeline

The tool typically operates in several phases:
1. **Probe Discovery**: Identifying potential perturbation points within the target codebase. Activated via the `--discovery-only` flag.
2. **Targeted Evaluation**: Systematically activating probes and monitoring test outcomes (pass/fail/error).
3. **Data Aggregation**: Collecting execution logs and state traces into a centralised format, supporting `stdout`, `html`, and `json` outputs.

### Output Artefacts

The system generates detailed artefacts for each evaluation run, typically stored within the target project's build directory (`target/perturb/`). These include:
* **Execution Logs (`execution.log`)**: Detailed diagnostic information from the analysis run.
* **Probe Registry (`probes.txt`)**: A catalogue of all discovered instrumentation points.
* **Hit Maps (`hits.txt`)**: Associations between specific tests and the probes they exercise.
* **Result Databases**: Comprehensive records of test outcomes (`test-outcomes.txt`) and execution traces (`perturbations.txt`).
* **Dashboard Artefacts**: `dashboard.html` & `source_cache.js`: The interactive UI and its source code cache (if `--format html` was used).

For large-scale evaluations, the tool supports batch processing (using `--batch`) and can aggregate results from multiple projects into a unified JSON database for comparative analysis.

## Visualisation

The tool includes an interactive HTML dashboard generator (via `--format html`). This dashboard provides a visual interface to explore perturbation results, view source code context for probes, and analyse the impact of state changes on test suite stability.