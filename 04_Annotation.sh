
#!/bin/bash

# =========================================================
# Step 4: Variant Annotation
# Project: VariantCalling_Pipeline_TumorNormal
# Sample: SRR1518158
# Reference: GRCh37 / hg19
# Chromosome: 22
# Tools: GATK Funcotator + VariantsToTable
# =========================================================

set -euo pipefail

# ---------------------------------------------------------
# 1. Define paths
# ---------------------------------------------------------

REF="/mnt/c/Users/kas2071/Desktop/figures/tmp/Referencefile/chr22.fa"

FUNCOTATOR_DATA="/mnt/c/Users/kas2071/Desktop/figures/tmp/Referencefile/Funcotator/funcotator_dataSources.v1.8.hg19.20230908g"

RESULTS="/mnt/c/Users/kas2071/Desktop/figures/tmp/results"

# Input VCF files from Step 3: Filtering
INPUT_SNP="${RESULTS}/analysis_ready_snps.vcf"
INPUT_INDEL="${RESULTS}/analysis_ready_indels.vcf"

# Annotated output files
SNP_ANNOTATED="${RESULTS}/filtered_snps_funcotated.vcf"
INDEL_ANNOTATED="${RESULTS}/filtered_indels_funcotated.vcf"

# Tabular output files
SNP_TABLE="${RESULTS}/output_snp.table"
INDEL_TABLE="${RESULTS}/output_indel.table"

# Summary file
SUMMARY="${RESULTS}/annotation_summary.txt"

# ---------------------------------------------------------
# 2. Check required files and tools
# ---------------------------------------------------------

echo "Checking required files..."

for FILE in "$REF" "$INPUT_SNP" "$INPUT_INDEL"; do
    if [[ ! -f "$FILE" ]]; then
        echo "ERROR: File not found: $FILE"
        exit 1
    fi
done

if [[ ! -d "$FUNCOTATOR_DATA" ]]; then
    echo "ERROR: Funcotator data sources directory not found."
    exit 1
fi

if ! command -v gatk >/dev/null 2>&1; then
    echo "ERROR: GATK is not installed or not in PATH."
    exit 1
fi

echo "All required files and tools are available."

# ---------------------------------------------------------
# 3. Remove previous outputs for clean reruns
# ---------------------------------------------------------

rm -f "$SNP_ANNOTATED" "$INDEL_ANNOTATED"
rm -f "$SNP_TABLE" "$INDEL_TABLE" "$SUMMARY"

# ---------------------------------------------------------
# 4. Annotate SNPs using GATK Funcotator
# ---------------------------------------------------------

echo "Starting SNP annotation..."

gatk Funcotator \
    --variant "$INPUT_SNP" \
    --reference "$REF" \
    --ref-version hg19 \
    --data-sources-path "$FUNCOTATOR_DATA" \
    --output-file-format VCF \
    -O "$SNP_ANNOTATED"

echo "SNP annotation completed."

# ---------------------------------------------------------
# 5. Annotate Indels using GATK Funcotator
# ---------------------------------------------------------

echo "Starting indel annotation..."

gatk Funcotator \
    --variant "$INPUT_INDEL" \
    --reference "$REF" \
    --ref-version hg19 \
    --data-sources-path "$FUNCOTATOR_DATA" \
    --output-file-format VCF \
    -O "$INDEL_ANNOTATED"

echo "Indel annotation completed."

# ---------------------------------------------------------
# 6. Convert annotated SNP VCF into a table
# ---------------------------------------------------------

echo "Converting annotated SNPs into a table..."

gatk VariantsToTable \
    -V "$SNP_ANNOTATED" \
    -F AC \
    -F AN \
    -F DP \
    -F AF \
    -F FUNCOTATION \
    -O "$SNP_TABLE"

echo "SNP table created."

# ---------------------------------------------------------
# 7. Convert annotated Indel VCF into a table
# ---------------------------------------------------------

echo "Converting annotated indels into a table..."

gatk VariantsToTable \
    -V "$INDEL_ANNOTATED" \
    -F AC \
    -F AN \
    -F DP \
    -F AF \
    -F FUNCOTATION \
    -O "$INDEL_TABLE"

echo "Indel table created."

# ---------------------------------------------------------
# 8. Count input and annotated variants
# ---------------------------------------------------------

SNP_INPUT_COUNT=$(grep -vc '^#' "$INPUT_SNP" || true)
INDEL_INPUT_COUNT=$(grep -vc '^#' "$INPUT_INDEL" || true)

SNP_ANNOTATED_COUNT=$(grep -vc '^#' "$SNP_ANNOTATED" || true)
INDEL_ANNOTATED_COUNT=$(grep -vc '^#' "$INDEL_ANNOTATED" || true)

# Count data rows in the tab-delimited tables
SNP_TABLE_COUNT=$(awk 'END {print (NR > 0 ? NR - 1 : 0)}' "$SNP_TABLE")
INDEL_TABLE_COUNT=$(awk 'END {print (NR > 0 ? NR - 1 : 0)}' "$INDEL_TABLE")

# ---------------------------------------------------------
# 9. Generate annotation summary
# ---------------------------------------------------------

echo "Generating annotation summary..."

{
    echo "=================================================="
    echo "             VARIANT ANNOTATION SUMMARY"
    echo "=================================================="
    echo
    echo "Project: VariantCalling_Pipeline_TumorNormal"
    echo "Sample: SRR1518158"
    echo "Reference genome: GRCh37 / hg19"
    echo "Chromosome: 22"
    echo "Annotation tool: GATK Funcotator"
    echo "Data sources: Funcotator v1.8 hg19"
    echo "Table conversion: GATK VariantsToTable"
    echo
    echo "--------------------------------------------------"
    echo "1. VARIANT COUNTS"
    echo "--------------------------------------------------"
    echo
    printf "%-15s %-15s %-15s %-15s\n" \
        "Variant Type" "Input" "Annotated" "Table Rows"

    printf "%-15s %-15s %-15s %-15s\n" \
        "SNPs" "$SNP_INPUT_COUNT" "$SNP_ANNOTATED_COUNT" "$SNP_TABLE_COUNT"

    printf "%-15s %-15s %-15s %-15s\n" \
        "Indels" "$INDEL_INPUT_COUNT" "$INDEL_ANNOTATED_COUNT" "$INDEL_TABLE_COUNT"

    echo
    echo "--------------------------------------------------"
    echo "2. ANNOTATION INFORMATION"
    echo "--------------------------------------------------"
    echo
    echo "Gene symbols"
    echo "Variant classification"
    echo "Variant type"
    echo "Transcript information"
    echo "Coding DNA changes"
    echo "Protein changes"
    echo "ClinVar annotations"
    echo "ACMG-related annotations"
    echo
    echo "--------------------------------------------------"
    echo "3. TABLE FIELDS"
    echo "--------------------------------------------------"
    echo
    echo "AC: Alternate allele count"
    echo "AN: Total allele number"
    echo "DP: Read depth"
    echo "AF: Allele frequency"
    echo "FUNCOTATION: Functional annotations"
    echo
    echo "--------------------------------------------------"
    echo "4. OUTPUT FILES"
    echo "--------------------------------------------------"
    echo
    echo "filtered_snps_funcotated.vcf"
    echo "filtered_indels_funcotated.vcf"
    echo "output_snp.table"
    echo "output_indel.table"
    echo "annotation_summary.txt"
    echo
    echo "--------------------------------------------------"
    echo "5. SOFTWARE"
    echo "--------------------------------------------------"
    echo
    echo "GATK Funcotator"
    echo "GATK VariantsToTable"
    echo
    echo "=================================================="
    echo "                 END OF SUMMARY"
    echo "=================================================="

} > "$SUMMARY"

# ---------------------------------------------------------
# 10. Final output verification
# ---------------------------------------------------------

echo
echo "=================================================="
echo "ANNOTATION PIPELINE COMPLETED"
echo "=================================================="

echo "Annotated SNPs: $SNP_ANNOTATED_COUNT"
echo "Annotated Indels: $INDEL_ANNOTATED_COUNT"

echo
echo "Generated files:"
ls -lh "$SNP_ANNOTATED" "$INDEL_ANNOTATED" \
       "$SNP_TABLE" "$INDEL_TABLE" "$SUMMARY"

echo
echo "Summary saved to: $SUMMARY"
