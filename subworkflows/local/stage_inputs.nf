include { LOCALIZE_SAMPLESHEET } from '../../modules/local/localize_samplesheet'

workflow STAGE_INPUTS {
    take:
    samplesheet  // file: CSV list of QC targets; `url` is a syn:// URI, cloud URI, or local path

    main:
    // Each file is staged into the tasks that read it and linked at this same path in all of them
    // (see COMPUTE_TEST), so dcqc only ever reads local files. /tmp is private to each container;
    // the session ID keeps runs apart when it isn't (e.g. Singularity binds the host's /tmp).
    local_root = "/tmp/dcqc-inputs/${workflow.sessionId}"

    // Resolving the files here makes Nextflow download them: syn:// through the nf-synapse plugin
    // (in the head job, using the SYNAPSE_AUTH_TOKEN secret), everything else natively
    staged = samplesheet.splitCsv(header: true, quote: '"').withIndex(1).collect { row, row_number ->
        if (!row.url) {
            error "Samplesheet row ${row_number} has no url"
        }
        // Like dcqc, treat relative local paths as relative to the samplesheet
        def data_file = row.url.contains('://')
            ? file(row.url, checkIfExists: true)
            : file(samplesheet.parent.resolve(row.url).toString(), checkIfExists: true)
        [ row_number, "${local_root}/${row_number}/${data_file.name}".toString(), data_file ]
    }

    ch_mapping =
        Channel.fromList(staged)
        | map { row_number, local_path, data_file -> "${row_number}\t${local_path}\t${data_file.name}\n" }
        | collectFile(name: 'staged_files.tsv', sort: true)

    ch_samplesheet = LOCALIZE_SAMPLESHEET(samplesheet, ch_mapping)

    ch_files = Channel.fromList(staged.collect { row_number, local_path, data_file -> [ local_path, data_file ] })

    emit:
    samplesheet = ch_samplesheet  // path: samplesheet with each url replaced by its local path
    files       = ch_files        // channel: [ val(local_path), path(data_file) ]
    mapping     = ch_mapping      // path: TSV of row number, local path, file name
}
