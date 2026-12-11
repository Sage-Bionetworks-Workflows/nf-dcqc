process COMPUTE_TEST {
    tag "$target_id"
    label 'process_single'
    label 'dcqc'

    input:
    // local_path/data_file: the target file and where dcqc expects it (see STAGE_INPUTS).
    // External tests don't read the file here, so they pass '' and [].
    tuple val(target_id), path(test_json), path("std_out.txt"), path("std_err.txt"), path("exit_code.txt"), val(local_path), path(data_file, stageAs: 'dcqc-input/*')

    output:
    tuple val(target_id), path("${test_json.baseName}.computed.json")

    when:
    task.ext.when == null || task.ext.when

    script:
    // Keep an existing link: where /tmp is shared, another task may already have made it.
    // ${data_file} is left unquoted because Nextflow already shell-escapes it (e.g. "new\ line.txt").
    def link_input = local_path ? """
    mkdir -p "\$(dirname '${local_path}')"
    [ -e '${local_path}' ] || ln -sfn "\$PWD"/${data_file} '${local_path}'
    """ : ''
    """
    export TMPDIR="./"
    ${link_input}
    dcqc compute-test "${test_json}" "${test_json.baseName}.computed.json"
    """
}
