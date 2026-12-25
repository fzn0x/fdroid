# MixMusic's F-Droid repository

[MixMusic](https://github.com/fzn0x/mixmusic) for Android phones and tablets, for F-Droid and the apps that read its repositories, such as Droid-ify and Neo Store. It holds the APKs of MixMusic's last three releases, as they are on its releases page: they update a MixMusic installed from there, and the other way round.

## Add it

In F-Droid, open Settings, Repositories, and the + button. Then scan the code on [the repository's page](https://mixmusic.functionx.dev/fdroid/), which also opens it in F-Droid on the phone, or enter this address:

```
https://mixmusic.functionx.dev/fdroid/repo?fingerprint=3D6FE8C1C678DEA97A8967DFFC47359D90D133B56DF4D212D060072A1D7083A8
```

Search for MixMusic, and install it. F-Droid offers each release from then on.

F-Droid shows two notes on it: YouTube Music and Spotify are not free network services, and from 0.5.15 the APK holds Discord's Social SDK, which is closed source.

## How it works

- [publish.yml](.github/workflows/publish.yml) looks for a new release every hour. `gh workflow run publish.yml -R fzn0x/fdroid` publishes at once. GitHub stops the hourly look after 60 days without a commit here, and each release published is one: `gh workflow enable publish.yml -R fzn0x/fdroid` turns it on again.
- [releases.sh](releases.sh) lists the last three releases, without the betas. [build.sh](build.sh) downloads their APKs, checks them against GitHub's digests and each release's `SHA256SUMS`, takes the listing from MixMusic's `fastlane/` folder and runs [fdroidserver](https://gitlab.com/fdroid/fdroidserver), which refuses an APK of another certificate than MixMusic's.
- `requirements.txt` pins fdroidserver and all it needs by their hashes, and `build-requirements.txt` what builds the packages PyPI has as source alone: setuptools, wheel and babel. To change a version: `echo fdroidserver==<version> | uv pip compile - --python-platform linux --python-version 3.12 --generate-hashes --no-header -o requirements.txt`
- The index is signed with a key of this repository alone, in the secrets `FDROID_KEYSTORE` (a PKCS12 file in base64, with the alias `repo`) and `FDROID_KEYSTORE_PASSWORD` of the environment `signing`, which only `main` may use. Its fingerprint is in `fingerprint.txt`, and the workflow takes no other key: with a new one, everybody has to add the repository again.
- A pull request builds the repository with a key made for that run, and publishes nothing.
- Pages serves it at `https://fzn0x.github.io/fdroid/repo`, its first address, and [MixMusic's website](https://github.com/fzn0x/mixmusic/blob/main/site/worker.mjs) passes those files on at `https://mixmusic.functionx.dev/fdroid/repo`. The index names both, so F-Droid takes the one that works.
- Neither address may ever change, as F-Droid follows no redirects. So this repository never gets a domain of its own, and neither does `fzn0x.github.io`.
