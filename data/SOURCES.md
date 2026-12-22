# Source boundaries

- [WISDM smartphone and smartwatch data, UCI 507](https://archive.ics.uci.edu/dataset/507/) supply the accelerometer and gyroscope streams. The 51 subject codes belong to the device analysis only. The phone and watch files of subjects 1637 to 1640 appear to be exchanged. `R/11_wisdm_tables.R` corrects the labels, and `output/tables/A8_device_swap_check.csv` holds the evidence.
- [SoccerMon, Zenodo record 10033832](https://zenodo.org/records/10033832) supplies the subjective archive. Only the training session and injury report files enter surveillance. Keep the raw archive and individual records local.
- R/30_method.R checks how often the intervals contain a known rate. It generates seasons in memory with seed 20261220, writes only the coverage table and uses no athlete records.

See R/paths.R for exact download URLs and expected SHA-256 fingerprints and output/logs/raw_file_checksums.csv for the verified local copies.
