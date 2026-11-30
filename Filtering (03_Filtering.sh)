
#!/bin/bash

# ============================================================
# Project: VariantCalling_Pipeline_TumorNormal
# Script: 03_Filtering.sh
#
# Purpose:
#   Filter low-quality SNPs and indels using GATK.
#
# Tools:
#   GATK VariantFiltration
#   GATK SelectVariants
#
# Reference:
#   GRCh37 / hg19 chromosome 22
#
# Sample:
#   SRR1518158
#
# Filtering criteria:
#   SNPs:
#     QD, FS, MQ, SOR, MQRankSum, ReadPosRankSum
#     Genotype DP and GQ
#
#   Indels:
#     QD, FS, SOR, ReadPosRankSum
#
# Outputs:
#   filtered_snps.vcf
#   filtered_indels.vcf
#   analysis_ready_snps.vcf
#   analysis_ready_indels.vcf
#   filtering_summary.csv
# ============================================================

set -euo pipefail

# ------------------------------------------------------------
# 1. Define input and output directories
# ------------------------------------------------------------

REF="/mnt/c/Users/kas2071/Desktop/figures/tmp/Referencefile/chr22.fa"

RESULTS="/mnt/c/Users/kas2071/Desktop/figures/tmp/results"

# Input VCF files
SNP_VCF="$RESULTS/raw_variants_snp.vcf"
INDEL_VCF="$RESULTS/raw_variants_indels.vcf"

# Output directory
OUTPUT_DIR="$RESULTS/filtered"

mkdir -p "$OUTPUT_DIR"

# ------------------------------------------------------------
# 2. Check required files and software
# ------------------------------------------------------------

if ! command -v gatk >/dev/null 2>&1; then
    echo "ERROR: GATK is not available."
    exit 1
fi

if [[ ! -f "$REF" ]]; then
    echo "ERROR: Reference FASTA not found: $REF"
    exit 1
fi

if [[ ! -f "$SNP_VCF" ]]; then
    echo "ERROR: SNP VCF not found: $SNP_VCF"
    exit 1
fi

if [[ ! -f "$INDEL_VCF" ]]; then
    echo "ERROR: Indel VCF not found: $INDEL_VCF"
    echo "Update INDEL_VCF to match your actual input filename."
    exit 1
fi

# ------------------------------------------------------------
# 3. SNP filtering
# ------------------------------------------------------------

echo "======================================"
echo "Starting SNP filtering..."
echo "======================================"

gatk VariantFiltration \
    -R "$REF" \
    -V "$SNP_VCF" \
    -O "$OUTPUT_DIR/filtered_snps.vcf" \
    --filter-name "QD_filter" \
    --filter-expression "QD < 2.0" \
    --filter-name "FS_filter" \
    --filter-expression "FS > 60.0" \
    --filter-name "MQ_filter" \
    --filter-expression "MQ < 40.0" \
    --filter-name "SOR_filter" \
    --filter-expression "SOR > 3.0" \
    --filter-name "MQRankSum_filter" \
    --filter-expression "MQRankSum < -12.5" \
    --filter-name "ReadPosRankSum_filter" \
    --filter-expression "ReadPosRankSum < -8.0" \
    --genotype-filter-expression "DP < 10" \
    --genotype-filter-name "DP_filter" \
    --genotype-filter-expression "GQ < 10" \
    --genotype-filter-name "GQ_filter"

# Extract SNPs passing site-level filters

gatk SelectVariants \
    -R "$REF" \
    -V "$OUTPUT_DIR/filtered_snps.vcf" \
    --exclude-filtered \
    -O "$OUTPUT_DIR/analysis_ready_snps.vcf"

echo "SNP filtering completed."

# ------------------------------------------------------------
# 4. Indel filtering
# ------------------------------------------------------------

echo "======================================"
echo "Starting indel filtering..."
echo "======================================"

gatk VariantFiltration \
    -R "$REF" \
    -V "$INDEL_VCF" \
    -O "$OUTPUT_DIR/filtered_indels.vcf" \
    --filter-name "QD_filter" \
    --filter-expression "QD < 2.0" \
    --filter-name "FS_filter" \
    --filter-expression "FS > 200.0" \
    --filter-name "SOR_filter" \
    --filter-expression "SOR > 10.0" \
    --filter-name "ReadPosRankSum_filter" \
    --filter-expression "ReadPosRankSum < -20.0" \
    --genotype-filter-expression "DP < 10" \
    --genotype-filter-name "DP_filter" \
    --genotype-filter-expression "GQ < 10" \
    --genotype-filter-name "GQ_filter"

# Extract indels passing site-level filters

gatk SelectVariants \
    -R "$REF" \
    -V "$OUTPUT_DIR/filtered_indels.vcf" \
    --exclude-filtered \
    -O "$OUTPUT_DIR/analysis_ready_indels.vcf"

echo "Indel filtering completed."

# ------------------------------------------------------------
# 5. Count variants
# ------------------------------------------------------------

count_variants() {
    grep -vc '^#' "$1" || true
}

SNP_TOTAL=$(count_variants "$SNP_VCF")
INDEL_TOTAL=$(count_variants "$INDEL_VCF")

SNP_PASS=$(count_variants "$OUTPUT_DIR/analysis_ready_snps.vcf")
INDEL_PASS=$(count_variants "$OUTPUT_DIR/analysis_ready_indels.vcf")

SNP_FILTERED=$((SNP_TOTAL - SNP_PASS))
INDEL_FILTERED=$((INDEL_TOTAL - INDEL_PASS))

TOTAL_PASS=$((SNP_PASS + INDEL_PASS))

# ------------------------------------------------------------
# 6. Generate filtering summary
# ------------------------------------------------------------

SUMMARY="$OUTPUT_DIR/filtering_summary.csv"

{
    echo "Variant_Type,Total,Retained,Not_Retained"
    echo "SNP,$SNP_TOTAL,$SNP_PASS,$SNP_FILTERED"
    echo "Indel,$INDEL_TOTAL,$INDEL_PASS,$INDEL_FILTERED"
    echo "Total,$((SNP_TOTAL + INDEL_TOTAL)),$TOTAL_PASS,$((SNP_FILTERED + INDEL_FILTERED))"
} > "$SUMMARY"

# ------------------------------------------------------------
# 7. Display results
# ------------------------------------------------------------

echo
echo "======================================"
echo "       VARIANT FILTERING SUMMARY"
echo "======================================"

echo "SNPs:"
echo "  Total:       $SNP_TOTAL"
echo "  Retained:    $SNP_PASS"
echo "  Not retained: $SNP_FILTERED"

echo
echo "Indels:"
echo "  Total:       $INDEL_TOTAL"
echo "  Retained:    $INDEL_PASS"
echo "  Not retained: $INDEL_FILTERED"

echo
echo "Total retained variants: $TOTAL_PASS"

echo
echo "Output files:"
echo "$OUTPUT_DIR/filtered_snps.vcf"
echo "$OUTPUT_DIR/filtered_indels.vcf"
echo "$OUTPUT_DIR/analysis_ready_snps.vcf"
echo "$OUTPUT_DIR/analysis_ready_indels.vcf"
echo "$SUMMARY"

echo
echo "Variant filtering completed successfully!"
