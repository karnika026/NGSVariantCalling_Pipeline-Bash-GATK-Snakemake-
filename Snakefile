
configfile: "config/config.yaml"

SAMPLE = config["sample"]
REF = config["reference"]
R1 = config["fastq_r1"]
R2 = config["fastq_r2"]
FUNCOTATOR_DATA = config["funcotator_data"]
OUT = config["results"]
THREADS = config["threads"]


# ==========================================
# FINAL OUTPUTS
# ==========================================

rule all:
    input:
        f"{OUT}/qc/{SAMPLE}_1_fastqc.html",
        f"{OUT}/qc/{SAMPLE}_2_fastqc.html",
        f"{OUT}/alignment/{SAMPLE}_dedup.bam",
        f"{OUT}/alignment/{SAMPLE}_dedup.bam.bai",
        f"{OUT}/variant_calling/raw_variants.vcf",
        f"{OUT}/filtering/analysis_ready_snps.vcf",
        f"{OUT}/filtering/analysis_ready_indels.vcf",
        f"{OUT}/annotation/filtered_snps_funcotated.vcf",
        f"{OUT}/annotation/filtered_indels_funcotated.vcf",
        f"{OUT}/tables/output_snp.table",
        f"{OUT}/tables/output_indel.table"


# ==========================================
# STEP 1: QUALITY CONTROL
# ==========================================

rule fastqc:
    input:
        r1=R1,
        r2=R2

    output:
        html1=f"{OUT}/qc/{SAMPLE}_1_fastqc.html",
        zip1=f"{OUT}/qc/{SAMPLE}_1_fastqc.zip",
        html2=f"{OUT}/qc/{SAMPLE}_2_fastqc.html",
        zip2=f"{OUT}/qc/{SAMPLE}_2_fastqc.zip"

    threads: 2

    shell:
        """
        mkdir -p {OUT}/qc

        fastqc \
            -t {threads} \
            -o {OUT}/qc \
            {input.r1} {input.r2}
        """


# ==========================================
# STEP 1: ALIGNMENT
# ==========================================

rule alignment:
    input:
        r1=R1,
        r2=R2,
        reference=REF

    output:
        bam=f"{OUT}/alignment/aligned_sorted.bam"

    threads: THREADS

    params:
        read_group=f"@RG\\tID:{SAMPLE}\\tSM:{SAMPLE}\\tPL:ILLUMINA"

    shell:
        """
        mkdir -p {OUT}/alignment

        bwa mem \
            -t {threads} \
            -R '{params.read_group}' \
            {input.reference} \
            {input.r1} \
            {input.r2} \
        | samtools sort \
            -@ {threads} \
            -o {output.bam} -
        """


# ==========================================
# STEP 1: BAM INDEXING
# ==========================================

rule index_aligned_bam:
    input:
        bam=f"{OUT}/alignment/aligned_sorted.bam"

    output:
        bai=f"{OUT}/alignment/aligned_sorted.bam.bai"

    shell:
        """
        samtools index {input.bam} {output.bai}
        """


# ==========================================
# STEP 1: DUPLICATE MARKING
# ==========================================

rule mark_duplicates:
    input:
        bam=f"{OUT}/alignment/aligned_sorted.bam",
        bai=f"{OUT}/alignment/aligned_sorted.bam.bai"

    output:
        bam=f"{OUT}/alignment/{SAMPLE}_dedup.bam",
        bai=f"{OUT}/alignment/{SAMPLE}_dedup.bam.bai",
        metrics=f"{OUT}/alignment/duplicate_metrics.txt"

    shell:
        """
        gatk MarkDuplicates \
            -I {input.bam} \
            -O {output.bam} \
            -M {output.metrics}

        samtools index {output.bam} {output.bai}
        """


# ==========================================
# STEP 2: VARIANT CALLING
# ==========================================

rule variant_calling:
    input:
        bam=f"{OUT}/alignment/{SAMPLE}_dedup.bam",
        bai=f"{OUT}/alignment/{SAMPLE}_dedup.bam.bai",
        reference=REF

    output:
        vcf=f"{OUT}/variant_calling/raw_variants.vcf"

    threads: THREADS

    shell:
        """
        mkdir -p {OUT}/variant_calling

        gatk HaplotypeCaller \
            -R {input.reference} \
            -I {input.bam} \
            -O {output.vcf}
        """


# ==========================================
# STEP 3: FILTERING SNPs AND INDELS
# ==========================================

rule filtering_snps:
    input:
        vcf=f"{OUT}/variant_calling/raw_variants.vcf"

    output:
        vcf=f"{OUT}/filtering/analysis_ready_snps.vcf"

    shell:
        """
        mkdir -p {OUT}/filtering

        gatk SelectVariants \
            -V {input.vcf} \
            -select-type SNP \
            -O {OUT}/filtering/raw_snps.vcf

        gatk VariantFiltration \
            -V {OUT}/filtering/raw_snps.vcf \
            --filter-expression \
            "QD < 2.0 || FS > 60.0 || SOR > 3.0 || MQ < 40.0 || MQRankSum < -12.5 || ReadPosRankSum < -8.0" \
            --filter-name "SNP_Quality_Filter" \
            --genotype-filter-expression "DP < 10 || GQ < 10" \
            --genotype-filter-name "LowDPorGQ" \
            -O {OUT}/filtering/snps_filtered.vcf

        gatk SelectVariants \
            -V {OUT}/filtering/snps_filtered.vcf \
            --exclude-filtered \
            -O {output.vcf}
        """


rule filtering_indels:
    input:
        vcf=f"{OUT}/variant_calling/raw_variants.vcf"

    output:
        vcf=f"{OUT}/filtering/analysis_ready_indels.vcf"

    shell:
        """
        gatk SelectVariants \
            -V {input.vcf} \
            -select-type INDEL \
            -O {OUT}/filtering/raw_indels.vcf

        gatk VariantFiltration \
            -V {OUT}/filtering/raw_indels.vcf \
            --filter-expression \
            "QD < 2.0 || FS > 200.0 || SOR > 10.0 || ReadPosRankSum < -20.0" \
            --filter-name "INDEL_Quality_Filter" \
            --genotype-filter-expression "DP < 10 || GQ < 10" \
            --genotype-filter-name "LowDPorGQ" \
            -O {OUT}/filtering/indels_filtered.vcf

        gatk SelectVariants \
            -V {OUT}/filtering/indels_filtered.vcf \
            --exclude-filtered \
            -O {output.vcf}
        """


# ==========================================
# STEP 4: FUNCTIONAL ANNOTATION
# ==========================================

rule annotate_snps:
    input:
        vcf=f"{OUT}/filtering/analysis_ready_snps.vcf",
        reference=REF

    output:
        vcf=f"{OUT}/annotation/filtered_snps_funcotated.vcf"

    params:
        data=FUNCOTATOR_DATA

    shell:
        """
        mkdir -p {OUT}/annotation

        gatk Funcotator \
            --variant {input.vcf} \
            --reference {input.reference} \
            --ref-version hg19 \
            --data-sources-path {params.data} \
            --output-file-format VCF \
            -O {output.vcf}
        """


rule annotate_indels:
    input:
        vcf=f"{OUT}/filtering/analysis_ready_indels.vcf",
        reference=REF

    output:
        vcf=f"{OUT}/annotation/filtered_indels_funcotated.vcf"

    params:
        data=FUNCOTATOR_DATA

    shell:
        """
        gatk Funcotator \
            --variant {input.vcf} \
            --reference {input.reference} \
            --ref-version hg19 \
            --data-sources-path {params.data} \
            --output-file-format VCF \
            -O {output.vcf}
        """


# ==========================================
# STEP 4: CONVERT ANNOTATED VCF TO TABLES
# ==========================================

rule snp_table:
    input:
        vcf=f"{OUT}/annotation/filtered_snps_funcotated.vcf"

    output:
        table=f"{OUT}/tables/output_snp.table"

    shell:
        """
        mkdir -p {OUT}/tables

        gatk VariantsToTable \
            -V {input.vcf} \
            -F AC \
            -F AN \
            -F DP \
            -F AF \
            -F FUNCOTATION \
            -O {output.table}
        """


rule indel_table:
    input:
        vcf=f"{OUT}/annotation/filtered_indels_funcotated.vcf"

    output:
        table=f"{OUT}/tables/output_indel.table"

    shell:
        """
        gatk VariantsToTable \
            -V {input.vcf} \
            -F AC \
            -F AN \
            -F DP \
            -F AF \
            -F FUNCOTATION \
            -O {output.table}
        """
