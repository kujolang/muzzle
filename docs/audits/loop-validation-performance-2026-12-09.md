# Loop validation performance

Muzzle validates the four required entry keys directly and reuses the already validated entry count. Consecutive iteration numbers and the validated count bound imply that every completed entry is within the current iteration. Shape, ordering and state checks otherwise retain the existing rules.

Four alternating samples inspected 70 synthetic loop histories with 40 entries each on Kujo 1.10.0 and Intel macOS. Against baseline a0f82b13837eea55b080286bfddfc319531b897d, median inspection time dropped from 725.65 ms to 155.36 ms, a 78.6% reduction. All eight complete inspection results had identical SHA-256 hashes. Timing includes bounded reads and validation.

The full quality gate passed with published Kujo 1.4.0, including 28 Python regressions, launcher behavior, process lifecycle, and installation.
