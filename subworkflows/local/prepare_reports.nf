include { CREATE_SUITE } from '../../modules/local/create_suite'
include { COMBINE_SUITES } from '../../modules/local/combine_suites'
include { UPDATE_INPUT } from '../../modules/local/update_input'
include { RESTORE_URLS } from '../../modules/local/restore_urls'

workflow PREPARE_REPORTS {
    take:
    ch_tests_computed  // channel: [ val(target_id), path(result_json) ]
    ch_input_csv  // channel: path(input_csv), urls pointing at local paths (see STAGE_INPUTS)
    ch_original_csv  // channel: path(original_csv), the samplesheet as given
    ch_mapping  // channel: path(mapping_tsv) from STAGE_INPUTS

    main:
    ch_tests_by_target = ch_tests_computed.groupTuple()

    ch_suites = CREATE_SUITE(ch_tests_by_target)

    ch_suites_collected = ch_suites.collect()

    ch_summary_report = COMBINE_SUITES(ch_suites_collected)

    ch_output_csv = UPDATE_INPUT(ch_summary_report, ch_input_csv)

    // Swap the local paths dcqc saw back to the samplesheet's original urls before publishing
    RESTORE_URLS(ch_summary_report, ch_output_csv, ch_original_csv, ch_mapping)

    emit:
    summary = RESTORE_URLS.out.suites  // channel: path(summary_json)
}
