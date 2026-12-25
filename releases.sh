#!/usr/bin/env bash
# Lists MixMusic's last three releases that have an APK for every chip, the
# newest first: the tag, and when it was published. Betas are left out.
set -euo pipefail
# shellcheck disable=SC2016 # jq's own variable
gh api --paginate "repos/${APP:-fzn0x/mixmusic}/releases?per_page=100" --jq '
  .[] | select((.draft or .prerelease) | not)
  | select(.tag_name | test("^v[0-9]+\\.[0-9]+\\.[0-9]+$"))
  | . as $r | [.assets[] | select(.state == "uploaded") | .name]
  | select(index("SHA256SUMS") and index("mixmusic-" + $r.tag_name[1:] + "-android.apk"))
  | $r.tag_name + " " + $r.published_at' | sort -t' ' -k1,1Vr | sed -n 1,3p
