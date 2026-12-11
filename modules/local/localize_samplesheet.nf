process LOCALIZE_SAMPLESHEET {
    label 'process_single'
    label 'dcqc'

    input:
    path samplesheet
    path mapping

    output:
    path "samplesheet.local.csv"

    when:
    task.ext.when == null || task.ext.when

    script:
    """
    samplesheet_urls.py localize "${samplesheet}" "${mapping}" samplesheet.local.csv
    """
}
