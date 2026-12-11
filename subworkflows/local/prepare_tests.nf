include { CREATE_TARGETS } from '../../modules/local/create_targets'
include { CREATE_TESTS } from '../../modules/local/create_tests'

workflow PREPARE_TESTS {
    take:
    ch_input  // file: CSV list of QC targets, urls pointing at local paths (see STAGE_INPUTS)
    ch_files  // channel: [ val(local_path), path(data_file) ]

    main:
    ch_targets_raw = CREATE_TARGETS(ch_input)

    ch_targets_parsed =
        ch_targets_raw
        | flatten
        | map {
            parsed = Utils.parseJson(it)
            [ parsed.id, it, parsed.files[0].url ]
        }

    ch_targets = ch_targets_parsed.map { target_id, target_json, url -> [ target_id, target_json ] }

    ch_target_files =
        ch_targets_parsed
        | map { target_id, target_json, url -> [ url, target_id ] }
        | join(ch_files, failOnMismatch: true)
        | map { local_path, target_id, data_file -> [ target_id, local_path, data_file ] }

    ch_tests_raw = CREATE_TESTS(ch_targets)

    ch_tests =
        ch_tests_raw
        | transpose
        | map { target_id, test ->
            parsed = Utils.parseJson(test)
            [ parsed.is_external_test, [ target_id, test ] ]
        }

    ch_tests_split =
        ch_tests
        | branch { is_external_test, it ->
            internal: !is_external_test
                return it
            external: is_external_test
                return it
        }

    emit:
    internal     = ch_tests_split.internal  // channel: [ val(target_id), path(test_json) ]
    external     = ch_tests_split.external  // channel: [ val(target_id), path(test_json) ]
    target_files = ch_target_files          // channel: [ val(target_id), val(local_path), path(data_file) ]
}
