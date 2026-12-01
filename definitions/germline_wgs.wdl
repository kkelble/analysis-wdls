version 1.0

import "types.wdl"

import "alignment_wgs.wdl" as aw
import "subworkflows/germline_detect_variants.wdl" as gdv
import "tools/bam_to_cram.wdl" as btc
import "tools/index_cram.wdl" as ic
import "tools/index_vcf.wdl" as iv

workflow germlineWgs {
  input {
    File reference
    File reference_fai
    File reference_dict
    File reference_alt
    File reference_amb
    File reference_ann
    File reference_bwt
    File reference_pac
    File reference_0123
    Array[SequenceData] sequence
    TrimmingOptions? trimming
    File omni_vcf
    File omni_vcf_tbi
    String picard_metric_accumulation_level
    Array[String] gvcf_gq_bands
    Array[Array[String]] intervals
    Int? ploidy
    File? qc_intervals
    File? variant_reporting_intervals
    File vep_cache_dir_zip
    String vep_ensembl_assembly
    String vep_ensembl_version
    String vep_ensembl_species
    Array[String]? vep_plugins
    String? coding_filter
    File? synonyms_file
    Boolean? annotate_coding_only
    Array[File] bqsr_known_sites
    Array[File] bqsr_known_sites_tbi
    Int? minimum_mapping_quality
    Int? minimum_base_quality
    Array[LabelledFile] per_base_intervals
    Array[LabelledFile] per_target_intervals
    Array[LabelledFile] summary_intervals
    Array[VepCustomAnnotation] vep_custom_annotations
    Array[String]? variants_to_table_fields
    Array[String]? variants_to_table_genotype_fields
    Array[String]? vep_to_table_fields
    Float germline_filter_maximum_population_allele_frequency
    String proband_name
  }

  call aw.alignmentWgs as alignmentAndQc {
    input:
    reference=reference,
    reference_fai=reference_fai,
    reference_dict=reference_dict,
    reference_alt=reference_alt,
    reference_amb=reference_amb,
    reference_ann=reference_ann,
    reference_bwt=reference_bwt,
    reference_pac=reference_pac,
    reference_0123=reference_0123,
    sequence=sequence,
    trimming=trimming,
    omni_vcf=omni_vcf,
    omni_vcf_tbi=omni_vcf_tbi,
    intervals=qc_intervals,
    picard_metric_accumulation_level=picard_metric_accumulation_level,
    bqsr_known_sites=bqsr_known_sites,
    bqsr_known_sites_tbi=bqsr_known_sites_tbi,
    minimum_mapping_quality=minimum_mapping_quality,
    minimum_base_quality=minimum_base_quality,
    per_base_intervals=per_base_intervals,
    per_target_intervals=per_target_intervals,
    summary_intervals=summary_intervals
  }

  call gdv.germlineDetectVariants as detectVariants {
    input:
    reference=reference,
    reference_fai=reference_fai,
    reference_dict=reference_dict,
    bam=alignmentAndQc.bam,
    bai=alignmentAndQc.bai,
    verify_bam_id_metrics=select_first([alignmentAndQc.qc_metrics.verify_bam_id_metrics]),
    gvcf_gq_bands=gvcf_gq_bands,
    intervals=intervals,
    ploidy=ploidy,
    vep_cache_dir_zip=vep_cache_dir_zip,
    synonyms_file=synonyms_file,
    annotate_coding_only=annotate_coding_only,
    limit_variant_intervals=variant_reporting_intervals,
    vep_custom_annotations=vep_custom_annotations,
    vep_ensembl_assembly=vep_ensembl_assembly,
    vep_ensembl_version=vep_ensembl_version,
    vep_ensembl_species=vep_ensembl_species,
    vep_plugins=vep_plugins,
    coding_filter=coding_filter,
    vep_to_table_fields=vep_to_table_fields,
    variants_to_table_fields=variants_to_table_fields,
    variants_to_table_genotype_fields=variants_to_table_genotype_fields,
    germline_filter_maximum_population_allele_frequency=germline_filter_maximum_population_allele_frequency,
    proband_name=proband_name
  }

  call iv.indexVcf as indexFilteredVcf {
    input: vcf=detectVariants.filtered_vcf
  }

  call iv.indexVcf as indexFinalVcf {
    input: vcf=detectVariants.final_vcf
  }

  call btc.bamToCram {
    input:
    bam=alignmentAndQc.bam,
    reference=reference,
    reference_fai=reference_fai,
    reference_dict=reference_dict
  }

  call ic.indexCram {
    input: cram=bamToCram.cram
  }

  output {
    File bam = alignmentAndQc.bam
    File bai = alignmentAndQc.bai
    File cram = indexCram.indexed_cram
    File crai = indexCram.indexed_cram_crai
    File mark_duplicates_metrics = alignmentAndQc.mark_duplicates_metrics
    QCMetrics qc_metrics = alignmentAndQc.qc_metrics
    File raw_vcf = detectVariants.raw_vcf
    File raw_vcf_tbi = detectVariants.raw_vcf_tbi
    File final_vcf = indexFinalVcf.indexed_vcf
    File final_vcf_tbi = indexFinalVcf.indexed_vcf_tbi
    File filtered_vcf = indexFilteredVcf.indexed_vcf
    File filtered_vcf_tbi = indexFilteredVcf.indexed_vcf_tbi
    File vep_summary = detectVariants.vep_summary
    File final_tsv = detectVariants.final_tsv
    File filtered_tsv = detectVariants.filtered_tsv
  }
}
