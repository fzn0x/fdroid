# MixMusic's F-Droid repository

[MixMusic](https://github.com/fzn0x/mixmusic) for Android phones and tablets, for F-Droid and the apps that read its repositories, such as Droid-ify and Neo Store. It holds the APKs of MixMusic's last three releases, as they are on its releases page: they update a MixMusic installed from there, and the other way round.

## Add it

In F-Droid, open Settings, Repositories, and the + button. Then scan the code on [the repository's page](https://fzn0x.github.io/fdroid/repo/), or enter this address:

```
https://fzn0x.github.io/fdroid/repo?fingerprint=FINGERPRINT
```

Search for MixMusic, and install it. F-Droid offers each release from then on.

F-Droid shows two notes on it: YouTube Music and Spotify are not free network services, and from 0.5.15 the APK holds Discord's Social SDK, which is closed source.

## How it works

- [publish.yml](.github/workflows/publish.yml) looks for a new release every hour. `gh workflow run publish.yml -R fzn0x/fdroid` publishes at once.
- [releases.sh](releases.sh) lists the last three releases, without the betas. [build.sh](build.sh) downloads their APKs, checks them against each release's `SHA256SUMS`, takes the listing from MixMusic's `fastlane/` folder and runs [fdroidserver](https://gitlab.com/fdroid/fdroidserver), which refuses an APK of another certificate than MixMusic's.
- `requirements.txt` pins fdroidserver and all it needs by their hashes. To change its version: `echo fdroidserver==<version> | uv pip compile - --python-platform linux --python-version 3.12 --generate-hashes --no-header -o requirements.txt`
- The index is signed with a key of this repository alone, in the secrets `FDROID_KEYSTORE` (a PKCS12 file in base64, with the alias `repo`) and `FDROID_KEYSTORE_PASSWORD`. Its fingerprint is in `fingerprint.txt`, and the workflow takes no other key: with a new one, everybody has to add the repository again.
- A pull request builds the repository with a key made for that run, and publishes nothing.
- The address must never change, as F-Droid follows no redirects. So this repository never gets a domain of its own, and neither does `fzn0x.github.io`.
