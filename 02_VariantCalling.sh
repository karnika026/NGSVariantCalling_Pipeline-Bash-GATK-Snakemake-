#!/usr/bin/env bash
# Variant calling and basic hard filtering with GATK 4
# Demonstration workflow: one sample, hg19/GRCh37 chromosome 22
#

# Optional path overrides:
#   REF=/path/to/chr22.fa \
#   BAM=/path/to/aligned_sorted_dedup_read.bam \
#   OUTDIR=/path/to/variant_results \
#   THREADS=4 \
#   bash scripts/02_variant_calling.sh
#
# Important:
# - This script assumes the BAM is coordinate-sorted, duplicate-marked,
#   indexed, and contains an appropriate read group.
# - BQSR is intentionally not included in this demonstration.
# - SNP/indel hard-filter thresholds below are conventional starting points,
#   not validated thresholds for every dataset.
# - Review coverage and genotype quality before biological interpretation.

set -euo pipefail

# ----------------------------
# 1. Input and output settings
# ----------------------------

REF="${REF:-data/reference/chr22.fa}"
BAM="${BAM:-results/alignment/aligned_sorted_dedup_read.bam}"
OUTDIR="${OUTDIR:-results/variants}"
THREADS="${THREADS:-4}"

mkdir -p "$OUTDIR"

RAW_VCF="$OUTDIR/raw_variants.vcf"
RAW_SNPS="$OUTDIR/raw_snps.vcf"
RAW_INDELS="$OUTDIR/raw_indels.vcf"

SNP_FILTERED="$OUTDIR/filtered_snps_annotated.vcf"
INDEL_FILTERED="$OUTDIR/filtered_indels_annotated.vcf"

PASS_SNPS="$OUTDIR/high_confidence_snps.vcf"
PASS_INDELS="$OUTDIR/high_confidence_indels.vcf"

# ----------------------------
# 2. Check tools and input files
# ----------------------------

for tool in gatk samtools; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "ERROR: Required tool '$tool' was not found in PATH." >&2
        exit 1
    fi
done

for file in "$REF" "$REF.fai" "${REF%.*}.dict" "$BAM" "$BAM.bai"; do
    if [[ ! -s "$file" ]]; then
        echo "ERROR: Required file is missing or empty: $file" >&2
        exit 1
    fi
done

echo "Reference: $REF"
echo "Input BAM: $BAM"
echo "Output directory: $OUTDIR"
echo

# ----------------------------
# 3. Variant calling
# ----------------------------

echo "[1/6] Running GATK HaplotypeCaller..."

gatk HaplotypeCaller \
    -R "$REF" \
    -I "$BAM" \
    -O "$RAW_VCF" \
    --native-pair-hmm-threads "$THREADS"

# ----------------------------
# 4. Separate SNPs and indels
# ----------------------------

echo "[2/6] Selecting SNPs..."

gatk SelectVariants \
    -R "$REF" \
    -V "$RAW_VCF" \
    --select-type-to-include SNP \
    -O "$RAW_SNPS"

echo "[3/6] Selecting indels..."

gatk SelectVariants \
    -R "$REF" \
    -V "$RAW_VCF" \
    --select-type-to-include INDEL \
    -O "$RAW_INDELS"

# ----------------------------
# 5. Apply SNP hard filters
# ----------------------------

echo "[4/6] Applying SNP hard filters..."

gatk VariantFiltration \
    -R "$REF" \
    -V "$RAW_SNPS" \
    --filter-name "LowQD" \
    --filter-expression "QD < 2.0" \
    --filter-name "StrandBiasFS" \
    --filter-expression "FS > 60.0" \
    --filter-name "StrandBiasSOR" \
    --filter-expression "SOR > 3.0" \
    --filter-name "LowMappingQuality" \
    --filter-expression "MQ < 40.0" \
    --filter-name "LowMQRankSum" \
    --filter-expression "MQRankSum < -12.5" \
    --filter-name "LowReadPosRankSum" \
    --filter-expression "ReadPosRankSum < -8.0" \
    -O "$SNP_FILTERED"

# ----------------------------
# 6. Apply indel hard filters
# ----------------------------

echo "[5/6] Applying indel hard filters..."

gatk VariantFiltration \
    -R "$REF" \
    -V "$RAW_INDELS" \
    --filter-name "LowQD" \
    --filter-expression "QD < 2.0" \
    --filter-name "StrandBiasFS" \
    --filter-expression "FS > 200.0" \
    --filter-name "StrandBiasSOR" \
    --filter-expression "SOR > 10.0" \
    --filter-name "LowReadPosRankSum" \
    --filter-expression "ReadPosRankSum < -20.0" \
    -O "$INDEL_FILTERED"

# ----------------------------
# 7. Retain records that pass all filters
# ----------------------------

echo "[6/6] Extracting PASS SNPs and indels..."

gatk SelectVariants \
    -R "$REF" \
    -V "$SNP_FILTERED" \
    --exclude-filtered \
    -O "$PASS_SNPS"

gatk SelectVariants \
    -R "$REF" \
    -V "$INDEL_FILTERED" \
    --exclude-filtered \
    -O "$PASS_INDELS"

# ----------------------------
# 8. Report record counts
# ----------------------------

count_records() {
    awk '!/^#/ {n++} END {print n+0}' "$1"
}

echo
echo "Variant-calling workflow completed."
echo "VCF record counts:"
printf "  Raw variants:       %s\n" "$(count_records "$RAW_VCF")"
printf "  Raw SNPs:           %s\n" "$(count_records "$RAW_SNPS")"
printf "  Raw indels:         %s\n" "$(count_records "$RAW_INDELS")"
printf "  PASS SNPs:          %s\n" "$(count_records "$PASS_SNPS")"
printf "  PASS indels:        %s\n" "$(count_records "$PASS_INDELS")"
echo
echo "Outputs written to: $OUTDIR"

