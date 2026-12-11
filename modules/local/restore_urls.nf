process RESTORE_URLS {
    label 'process_single'
    label 'dcqc'

    input:
    path suites_file, stageAs: 'local/suites.json'
    path output_csv, stageAs: 'local/output.csv'
    path samplesheet, stageAs: 'original/*'
    path mapping

    output:
    path "suites.json", emit: suites
    path "output.csv",  emit: csv

    when:
    task.ext.when == null || task.ext.when

    script:
    """
    samplesheet_urls.py restore "${samplesheet}" "${mapping}" "${output_csv}" "${suites_file}" output.csv suites.json
    """
}
