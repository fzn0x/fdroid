#!/usr/bin/env bash
# Lists MixMusic's last three releases that have an APK for every chip, the
# newest first: the tag, when it was published, and the APK's digest, so that
# a release built again is seen. Betas are left out. It fails when the newest
# release has no APK, as when it is being built again: leaving it out would
# take it from everybody.
set -euo pipefail
# shellcheck disable=SC2016 # jq's own variables
all=$(gh api --paginate "repos/${APP:-fzn0x/mixmusic}/releases?per_page=100" --jq '
  .[] | select((.draft or .prerelease) | not)
  | select(.tag_name | test("^v[0-9]+\\.[0-9]+\\.[0-9]+$"))
  | . as $r | [.assets[] | select(.state == "uploaded")] as $files
  | ($files | map(select(.name == "mixmusic-" + $r.tag_name[1:] + "-android.apk")) | first | .digest) as $digest
  | (if any($files[]; .name == "SHA256SUMS") then $digest else null end) as $digest
  | $r.tag_name + " " + $r.published_at + " " + ($digest // "none")' | sort -t' ' -k1,1Vr)
[ -n "$all" ] || { echo "::error::MixMusic has no release" >&2; exit 1; }
newest=$(sed -n 1p <<< "$all")
[ "${newest##* }" != none ] || { echo "::error::${newest%% *} has no APK, or no SHA256SUMS, now" >&2; exit 1; }
sed '/ none$/d' <<< "$all" | sed -n 1,3p
