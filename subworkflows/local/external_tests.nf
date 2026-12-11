include { CREATE_PROCESS } from '../../modules/local/create_process'
include { RUN_PROCESS } from '../../modules/local/run_process'
include { COMPUTE_TEST } from '../../modules/local/compute_test'

workflow EXTERNAL_TESTS {
    take:
    ch_tests         // channel: [ val(target_id), path(test_json) ]
    ch_target_files  // channel: [ val(target_id), val(local_path), path(data_file) ]

    main:
    ch_processes_raw = CREATE_PROCESS(ch_tests)

    // The process command refers to the target file by name, so stage it into RUN_PROCESS
    ch_processes =
        ch_processes_raw
        | combine(ch_target_files, by: 0)
        | map { target_id, test, cmd, local_path, data_file ->
            parsed = Utils.parseJson(cmd)
            [ target_id, test, data_file, parsed.container, parsed.cpus, parsed.memory, parsed.command ]
        }

    ch_process_outputs = RUN_PROCESS(ch_processes)

    // Computing an external test only reads the process outputs, not the target file
    ch_tests_computed = COMPUTE_TEST(ch_process_outputs.map { it + [ '', [] ] })

    emit:
    results = ch_tests_computed  // channel: [ val(target_id), path(result_json) ]
}
