#!/usr/bin/env python3
"""Swap samplesheet URLs for the local paths dcqc reads input files from, and back again.

Nextflow downloads every input file itself (syn:// URIs through the nf-synapse plugin) and stages it
into each task that reads it, linked at the same local path in every task. So dcqc only ever sees
local files and never needs Synapse or cloud credentials.

    localize: point the samplesheet's url column at those local paths, before dcqc runs.
    restore:  put the original URLs (and file names) back into dcqc's output.csv and suites.json.

The mapping TSV has one line per samplesheet row: <row number (1-based)> <local path> <file name>.
"""

import argparse
import csv
import json


def read_mapping(path):
    with open(path, newline="") as handle:
        return {
            int(row_number): (local_path, name) for row_number, local_path, name in csv.reader(handle, delimiter="\t")
        }


def read_rows(path):
    with open(path, newline="") as handle:
        reader = csv.DictReader(handle)
        return reader.fieldnames, list(reader)


def write_rows(path, fieldnames, rows):
    with open(path, "w", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames)
        writer.writeheader()
        writer.writerows(rows)


def check_row_count(rows, expected, what):
    if len(rows) != expected:
        raise SystemExit(f"{what} has {len(rows)} rows, expected {expected}")


def localize(args):
    mapping = read_mapping(args.mapping)
    fieldnames, rows = read_rows(args.samplesheet)
    check_row_count(rows, len(mapping), "Samplesheet")
    for row_number, row in enumerate(rows, start=1):
        row["url"] = mapping[row_number][0]
    write_rows(args.output, fieldnames, rows)


def restore(args):
    mapping = read_mapping(args.mapping)
    _, original_rows = read_rows(args.samplesheet)
    check_row_count(original_rows, len(mapping), "Samplesheet")

    # `dcqc update-csv` writes one row per samplesheet row, in the same order
    fieldnames, rows = read_rows(args.output_csv)
    check_row_count(rows, len(original_rows), args.output_csv)
    for original, row in zip(original_rows, rows):
        row["url"] = original["url"]
    write_rows(args.restored_csv, fieldnames, rows)

    originals = {
        local_path: (original_rows[row_number - 1]["url"], name) for row_number, (local_path, name) in mapping.items()
    }
    with open(args.suites) as handle:
        suites = json.load(handle)
    for suite in suites:
        for file in suite["target"]["files"]:
            if file["url"] in originals:
                file["url"], file["name"] = originals[file["url"]]
                # The local copy only ever existed inside the tasks, so there's no path worth reporting
                file["local_path"] = None
    with open(args.restored_suites, "w") as handle:
        json.dump(suites, handle, indent=2)
        handle.write("\n")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    subparsers = parser.add_subparsers(required=True)

    localize_parser = subparsers.add_parser("localize", help="Point samplesheet URLs at the local paths")
    localize_parser.add_argument("samplesheet")
    localize_parser.add_argument("mapping")
    localize_parser.add_argument("output")
    localize_parser.set_defaults(func=localize)

    restore_parser = subparsers.add_parser("restore", help="Put the original URLs back into dcqc's outputs")
    restore_parser.add_argument("samplesheet", help="Original samplesheet")
    restore_parser.add_argument("mapping")
    restore_parser.add_argument("output_csv", help="output.csv from dcqc update-csv")
    restore_parser.add_argument("suites", help="suites.json from dcqc combine-suites")
    restore_parser.add_argument("restored_csv")
    restore_parser.add_argument("restored_suites")
    restore_parser.set_defaults(func=restore)

    args = parser.parse_args()
    args.func(args)


if __name__ == "__main__":
    main()
