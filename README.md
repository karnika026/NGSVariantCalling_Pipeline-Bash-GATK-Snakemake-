# VariantCalling_Pipeline_TumorNormal

## Pipeline Summary

**FASTQ → QC → Alignment → BAM Processing → Variant Calling → Filtering → Annotation → Snakemake Automation**

**VariantCalling_Pipeline_TumorNormal** is a hybrid Bash-based bioinformatics pipeline for next-generation sequencing (NGS) read processing, variant calling, filtering, and functional annotation, with workflow automation using Snakemake.

This repository demonstrates a modular and reproducible variant analysis workflow using standard bioinformatics tools. The current implementation uses paired-end sequencing reads from a single sample and focuses on chromosome 22.

## Project Scope

The long-term objective is to develop a reproducible tumor–normal variant-calling workflow capable of identifying and characterizing somatic and germline variants.

The current demonstration focuses on single-sample germline variant calling using GATK HaplotypeCaller. The workflow is being developed incrementally, with Snakemake automation added after the individual pipeline steps have been implemented.

## Dataset Information

- **Data Type:** Paired-end FASTQ sequencing reads
- **Sample:** SRR1518158
- **Reference Genome:** GRCh37 / hg19
- **Chromosome:** Chromosome 22
- **Variant Calling:** GATK HaplotypeCaller
- **Data Source:** Public sequencing dataset
- **Note:** Raw sequencing data and large intermediate files are not included in this repository.

The two FASTQ files represent the forward and reverse reads of one biological sample, not separate tumor and normal samples.

## Research Objective

To establish a reproducible NGS variant analysis workflow that processes sequencing reads, identifies candidate variants, applies quality filters, and annotates variants with gene-level and functional information.

The current single-sample analysis serves as a foundation for future matched tumor–normal somatic variant analysis.

## Bioinformatics Tools

- **FastQC** – Sequencing quality control
- **BWA-MEM** – Read alignment to the reference genome
- **SAMtools** – BAM sorting, indexing, and alignment statistics
- **GATK 4** – Variant calling, variant filtering, and functional annotation
- **Funcotator** – Functional annotation of variants
- **Snakemake** – Workflow automation and reproducibility
- **Bash** – Pipeline scripting

All command-line tools were executed in a Linux environment using Windows Subsystem for Linux 2 (WSL2).

## Analysis Workflow

### 1. Preprocessing (`01_Preprocessing.sh`)

- Quality control of raw FASTQ files
- Alignment of paired-end reads using BWA-MEM
- BAM sorting and indexing using SAMtools
- Duplicate marking using GATK MarkDuplicates
- Generation of alignment statistics

**Output:** Processed and indexed BAM file.

### 2. Variant Calling (`02_VariantCalling.sh`)

- Variant detection using GATK HaplotypeCaller
- Generation of raw VCF files
- Extraction of SNP variants for downstream analysis

**Output:** Raw VCF and SNP VCF files.

### 3. Filtering (`03_Filtering.sh`)

Quality-based filtering of SNPs and indels using GATK.

Filtering criteria include:

- Quality by Depth (QD)
- Fisher Strand (FS)
- Strand Odds Ratio (SOR)
- Mapping Quality (MQ)
- Mapping Quality Rank Sum Test (MQRankSum)
- Read Position Rank Sum Test (ReadPosRankSum)
- Genotype-level read depth (DP)
- Genotype quality (GQ)

**Output:**
- Filtered SNP VCF
- Filtered indel VCF
- Filtering summary report

### 4. Annotation (`04_Annotation.sh`)

Functional annotation of filtered variants using GATK Funcotator.

Annotation includes:

- Gene symbols and genomic context
- Variant classification
- Transcript information
- Coding DNA and protein changes, when applicable
- ClinVar and other available annotation fields

The annotated VCF files are also converted into tabular output using GATK VariantsToTable.

**Output:**
- Annotated SNP VCF
- Annotated indel VCF
- SNP annotation table
- Indel annotation table
- Annotation summary report

### 5. Snakemake Automation (Snakefile, config.yaml)

The four Bash steps are orchestrated by a Snakemake workflow, configured through config.yaml.

Runs each step in dependency order from a single command
Reruns only the steps whose inputs have changed
Reads the sample name, reference, and paths from config.yaml instead of hardcoding them


Tested with Snakemake [version] on Ubuntu (WSL2), using the chromosome 22 demonstration dataset.

How to Run
Install the required tools: FastQC, BWA, SAMtools, GATK 4.6.2.0, and Snakemake.
Place the reference genome and FASTQ files as described in config.yaml.
Check the workflow without running it:
snakemake -n
Run the workflow:
snakemake -c 4
To rebuild everything from scratch:
snakemake -c 4 --forceall

Final outputs: filtered SNP and indel VCFs, annotated VCFs, annotation tables, and the filtering and annotation summary reports.



## Repository Structure

```text
VariantCalling_Pipeline_TumorNormal/
│
├── scripts/
│   ├── 01_Preprocessing.sh
│   ├── 02_VariantCalling.sh
│   ├── 03_Filtering.sh
│   └── 04_Annotation.sh
|   └── 05_Snakemake Automation
│
├── workflow/
│   └── Snakefile
│
├── config/
│   └── config.yaml
│
├── summaries/
│   ├── filtering_summary.txt
│   └── annotation_summary.txt
│
├── tables/
│   ├── output_snp.table
│   └── output_indel.table
│
├── data/
│   ├── raw/
│   └── processed/
│
├── figures/
│
├── README.md
└── .gitignore
```

## Outputs

The pipeline generates:

- Processed and indexed BAM files
- Raw variant VCF files
- Filtered SNP and indel VCF files
- Functionally annotated VCF files
- SNP and indel annotation tables
- Alignment and filtering statistics
- Filtering and annotation summary reports

## Example Results

The current filtering stage produced:

| Variant category | Retained variants |
|---|---:|
| SNPs | 817 |
| Indels | 155 |
| Total | 972 |

The SNP annotation workflow successfully annotated 817 SNP records using Funcotator.

These results represent the current chromosome 22 demonstration dataset. They should not be interpreted as a comprehensive or high-confidence biological variant profile.

**Important:** Site-level filtering and genotype-level filtering are distinct. The retained VCF record counts do not establish that every genotype passed the DP and GQ thresholds.

## Limitations

- The current implementation processes one sequencing sample rather than a matched tumor–normal pair.
- GATK HaplotypeCaller is used for germline variant calling; somatic calling requires a matched tumor–normal workflow, for example using GATK Mutect2.
- Analysis is restricted to chromosome 22.
- Only a subset of sequencing spots was downloaded for this demonstration.
- Mapping rate was approximately 2.02% in the current alignment, which may reflect the restricted reference and dataset selection.
- The limited coverage and restricted genomic scope mean that results should not be used for robust biological conclusions.
- Variant calling accuracy depends on sequencing depth, read quality, reference compatibility, and other experimental factors.
- Functional annotation depends on the availability and version of external annotation databases.

## Future Directions

- Extend analysis to additional chromosomes or the whole genome
- Implement matched tumor–normal somatic variant calling using GATK Mutect2
- Multi-sample variant analysis
- Copy number variation (CNV) analysis
- Variant visualization and mutational profiling
- Integration with transcriptomic and multi-omics datasets

## Data Availability

Raw sequencing data should be obtained from the relevant public repository or supplied by the user.

Large raw sequencing files, reference genome files, intermediate BAM files, and generated VCF files are not included in this repository.

Processed outputs and analysis summaries are generated during pipeline execution.

## Computational Environment

This pipeline was developed and executed using:

- Windows 11
- Windows Subsystem for Linux 2 (WSL2)
- Ubuntu Linux
- GATK 4.6.2.0
- R / Python where applicable

The WSL2 environment enables execution of standard Linux-based bioinformatics tools on a Windows system.

