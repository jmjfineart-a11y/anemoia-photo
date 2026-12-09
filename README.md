# Anemoia Photo

An independent native Rust image editor based on PhotoCraft 0.24.3, with Anemoia styling and a separate app identity and settings profile. This repository contains the Anemoia source overlay, a synthetic PSD fixture and the Mac build workflow. The workflow reconstructs the exact source from the pinned [PhotoCraft revision](https://github.com/storytold/photocraft/tree/618d1b93812fb266ce4be52c345dc55b2d26bccd) and verifies the overlay against its file manifest.

## Mac test build

This repository uses standard GitHub hosted Mac runners in a public repository. The workflow checks app signing and disk image integrity and tests a layered PSD read and write with the CLI. It does not substitute for testing editing in the actual desktop interface. The test image is signed for local development but is not Apple notarized. It is saved as a **draft release**, with no public binary release and no Actions artifact upload.

## Licenses

See LICENSE-MIT, LICENSE-APACHE, NOTICE and ANEMOIA-MODIFICATIONS.txt. Third party font and icon attributions are included in the assembled source. Anemoia Photo is not affiliated with PhotoCraft or Adobe.
