# Stopokhod F-Droid repository

Self-hosted F-Droid repository with official **Stopokhod / Стопоход** builds published by the
author.

- **Repository URL:** <https://ruchej-dev.github.io/stopokhod-fdroid/fdroid/repo>
- **Repository signing key (SHA-256):** `CBA0D532D307D3354AAD2907AF3883EA16490626FFE453F4EFDF9E3B14C4DA64`
- **Source code:** <https://github.com/ruchej-dev/stopokhod>
- **License:** [Stopokhod Non-Commercial License 1.1](https://github.com/ruchej-dev/stopokhod/blob/main/LICENSE)

## Add to F-Droid

1. Open F-Droid → **Settings → Repositories → +**.
2. Enter the repository URL:
   `https://ruchej-dev.github.io/stopokhod-fdroid/fdroid/repo`
3. Verify the signing key fingerprint:
   `CBA0D532D307D3354AAD2907AF3883EA16490626FFE453F4EFDF9E3B14C4DA64`
4. Refresh the repository list and install **Стопоход / Stopokhod** (`com.stopokhod.app`).

The APK in this repository is the same signed release APK published in
[Stopokhod GitHub Releases](https://github.com/ruchej-dev/stopokhod/releases), served through an
F-Droid repository index signed with the repository key above. Because the APK signing key is the
same in both channels, one can replace the other; the F-Droid repository key only authenticates the
repository index itself.

## Updating after a new Stopokhod release

The repository is rebuilt from a published tag/release of `ruchej-dev/stopokhod`:

- manually run the **Update F-Droid repo** workflow in this repository and pass the released
  version (for example `1.5.0`), or
- run locally:

  ```bash
  FDROID_KEYSTORE_FILE="$HOME/.config/stopokhod-fdroid/repo-keystore.p12" \
  FDROID_KEYSTORE_PASSWORD="$(cat "$HOME/.config/stopokhod-fdroid/repo-keystore-password.txt")" \
  tools/update-repo.sh 1.5.0
  ```

  Prerequisites: JDK 17+, Android SDK build-tools (`apksigner`), `fdroidserver` (`pip install
  fdroidserver`), `curl`.

The workflow uses repository secrets `FDROID_KEYSTORE_BASE64` and `FDROID_KEYSTORE_PASSWORD`;
the keystore and password are never committed. Keep an offline backup of the keystore and
password: losing them means a new repository signing key/fingerprint and users would have to
re-add the repository.

## License

The repository tooling is part of Stopokhod and distributed under the
[Stopokhod Non-Commercial License 1.1](https://github.com/ruchej-dev/stopokhod/blob/main/LICENSE).
Unmodified copies may be redistributed free of charge with attribution, links, application name,
package name and icon preserved; modification, rebranding, advertising and paid features are
prohibited without the author's prior written permission.
