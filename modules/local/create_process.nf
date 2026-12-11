process CREATE_PROCESS {
    tag "$target_id"
    label 'process_single'
    label 'dcqc'

    input:
    tuple val(target_id), path(test_json)

    output:
    // The target file reaches RUN_PROCESS from Nextflow (see EXTERNAL_TESTS); dcqc's process JSON
    // only needs its name, so nothing is staged here
    tuple val(target_id), path(test_json), path("${test_json.baseName}.process.json")

    when:
    task.ext.when == null || task.ext.when

    script:
    """
    export TMPDIR="./"
    dcqc create-process "${test_json}" "${test_json.baseName}.process.json"
    """
}
