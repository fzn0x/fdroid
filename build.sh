#!/usr/bin/env bash
# Makes the repository of the releases in releases.txt (see releases.sh), as
# Pages serves it, in site/. It needs keystore.p12, the key that signs the
# index, its password in FDROID_KEYSTORE_PASSWORD, and fdroidserver, a JDK,
# apksigner, aapt2, gh and jq on the PATH.
set -euo pipefail
app=${APP:-fzn0x/mixmusic}
# The first version whose APK holds Discord's SDK, 0.5.15.
discord=515

rm -rf repo site tmp metadata config.yml
mkdir -p repo tmp metadata/app.mixmusic site
cp config.in.yml config.yml
chmod 600 config.yml keystore.p12
mapfile -t releases < releases.txt
[ "${#releases[@]}" -gt 0 ] || { echo "::error::releases.txt is empty"; exit 1; }

# The APKs, as GitHub and their releases' SHA256SUMS have them.
for release in "${releases[@]}"; do
  read -r tag published digest <<< "$release"
  apk=mixmusic-${tag#v}-android.apk
  gh release download "$tag" -R "$app" -p "$apk" -p SHA256SUMS -D "tmp/$tag"
  (cd "tmp/$tag" && awk -v apk="$apk" '$2 == apk || $2 == "*" apk' SHA256SUMS > sum && [ -s sum ] && sha256sum -c sum && echo "${digest#sha256:}  $apk" | sha256sum -c)
  mv "tmp/$tag/$apk" repo/
  # Its time is the day F-Droid shows the version was added.
  touch -d "$published" "repo/$apk"
done

# The listing, of the newest release, or of main for one from before it.
newest=${releases[0]%% *}
for ref in "$newest" main; do
  gh api "repos/$app/tarball/$ref" > tmp/source.tar.gz
  tar -xzf tmp/source.tar.gz -C metadata/app.mixmusic --strip-components=4 --wildcards '*/fastlane/metadata/android/*' 2> /dev/null || true
  [ -d metadata/app.mixmusic/en-US ] && break
done
# A link could show a file of this machine as MixMusic's text.
find metadata -type l -delete
[ -d metadata/app.mixmusic/en-US ] || { echo "::error::no store listing in $app"; exit 1; }
cp metadata/app.mixmusic/en-US/images/icon.png icon.png

# The versions, the oldest first. What the APK says is what F-Droid compares.
{
  cat app.mixmusic.in.yml
  echo "Builds:"
  for ((i = ${#releases[@]} - 1; i >= 0; i--)); do
    tag=${releases[i]%% *}
    read -r id code name < <(aapt2 dump badging "repo/mixmusic-${tag#v}-android.apk" |
      sed -n "s/^package: name='\([^']*\)' versionCode='\([0-9]*\)' versionName='\([^']*\)'.*/\1 \2 \3/p") || true
    [ "$id $name" = "app.mixmusic ${tag#v}" ] || { echo "::error::the APK of $tag is $id $name" >&2; exit 1; }
    echo "  - versionName: $name"
    echo "    versionCode: $code"
    if [ "$code" -ge "$discord" ]; then
      echo "    antifeatures:"
      echo "      NonFreeComp:"
      echo "        en-US: The APK holds Discord's Social SDK, which is closed source."
    fi
  done
  echo "CurrentVersion: $name"
  echo "CurrentVersionCode: $code"
} > metadata/app.mixmusic.yml

fdroid update --use-date-from-apk

# What it made, before anybody gets it.
want=$(sed 's/^v//; s/ .*//' releases.txt | sort -V | paste -sd' ')
got=$(jq -r '.packages["app.mixmusic"].versions[].manifest.versionName' repo/index-v2.json | sort -V | paste -sd' ')
[ "$got" = "$want" ] || { echo "::error::the index has '$got', not '$want'"; exit 1; }
jq -e --argjson discord "$discord" '
  .repo.address == "https://mixmusic.functionx.dev/fdroid/repo"
  and [.repo.mirrors[].url] == [.repo.address, "https://fzn0x.github.io/fdroid/repo"]
  and (.packages | keys) == ["app.mixmusic"]
  and (.packages["app.mixmusic"] | (.metadata.name | length) > 1
    and (.versions | all(.releaseChannels == null
      and (.antiFeatures | has("NonFreeNet"))
      and ((.antiFeatures | has("NonFreeComp")) == (.manifest.versionCode >= $discord)))))' repo/index-v2.json > /dev/null ||
  { echo "::error::the index isn't as it should be"; jq '.repo.address, .repo.mirrors, .packages["app.mixmusic"].versions' repo/index-v2.json; exit 1; }
# fdroidserver only warns when Java doesn't sign the old index.
for f in entry.jar index-v1.jar; do
  jar tf "repo/$f" | grep '^META-INF/.*\.RSA$' > /dev/null || { echo "::error::$f isn't signed"; exit 1; }
done

# The builds' logs aren't for anybody.
rm -rf repo/status
mv repo site/repo
cp index.html site/
du -sh site
