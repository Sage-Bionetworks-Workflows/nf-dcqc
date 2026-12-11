include { COMPUTE_TEST } from '../../modules/local/compute_test'

workflow INTERNAL_TESTS {
    take:
    ch_tests         // channel: [ val(target_id), path(test_json) ]
    ch_target_files  // channel: [ val(target_id), val(local_path), path(data_file) ]

    main:
    ch_tests_extra =
        ch_tests
        | combine(ch_target_files, by: 0)
        | map { target_id, test_json, local_path, data_file ->
            dummy_file = file("${projectDir}/testdata/dummy.txt")
            [ target_id, test_json, dummy_file, dummy_file, dummy_file, local_path, data_file ]
        }

    ch_tests_computed = COMPUTE_TEST(ch_tests_extra)

    emit:
    results = ch_tests_computed  // channel: [ val(target_id), path(result_json) ]
}
