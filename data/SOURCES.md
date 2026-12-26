# Data source

[SoccerMon, Zenodo record 10033832](https://zenodo.org/records/10033832), file `subjective.zip`. Only the training session and injury report files are used. The raw file and the records of individual athletes stay on the local computer and are not in this repository.

The download URL and the expected SHA-256 hash are in [`R/paths.R`](../R/paths.R), and the hash of the file that was used is in [`output/logs/raw_file_checksums.csv`](../output/logs/raw_file_checksums.csv).

The coverage simulation in [`R/30_coverage.R`](../R/30_coverage.R) uses no athlete records.
