#!/usr/bin/env bash
# Downloads mctest from nsider4/mctest-releases, checks it against the sha256 the workflow pins, puts it on PATH and,
# given a license key, activates it for this repo. Inputs come in as environment variables, never pasted into code.
set -euo pipefail

v=${MCTEST_VERSION_IN:-}
sha=$(printf '%s' "${MCTEST_SHA256_IN:-}" | tr 'A-F' 'a-f')
key=${MCTEST_LICENSE_IN:-}
base=${MCTEST_RELEASES_URL:-https://github.com/nsider4/mctest-releases/releases/download}

[[ $v =~ ^[0-9A-Za-z.+-]{1,40}$ ]] || { echo "::error::not a mctest version: '$v'"; exit 1; }
[[ $sha =~ ^[0-9a-f]{64}$ ]] || { echo "::error::sha256 must be the 64 hex characters from the release's .sha256 file"; exit 1; }

dir="${RUNNER_TEMP:?}/mctest-$v"
rm -rf "$dir"
mkdir -p "$dir"
file="$dir/mctest-$v.tar.gz"
curl -fsSL --retry 3 --retry-delay 2 -o "$file" "$base/v$v/mctest-$v.tar.gz" \
  || { echo "::error::couldn't download mctest $v from nsider4/mctest-releases"; exit 1; }
if command -v sha256sum >/dev/null; then got=$(sha256sum "$file" | cut -d' ' -f1); else got=$(shasum -a 256 "$file" | cut -d' ' -f1); fi
if [ "$got" != "$sha" ]; then
  echo "::error::mctest $v's download doesn't match the pinned sha256 (it has $got); not using it"
  exit 1
fi
tar -xzf "$file" -C "$dir"
rm -f "$file"
echo "$dir/mctest" >> "${GITHUB_PATH:?}"

# mctest needs Java 21, and setup-java may have pointed JAVA_HOME at the plugin's build Java
java=""
for j in "${JAVA_HOME_21_X64:-}" "${JAVA_HOME_21_ARM64:-}"; do
  if [ -n "$j" ] && [ -x "$j/bin/java" ]; then java="$j/bin/java"; break; fi
done
if [ -n "$java" ]; then echo "MCTEST_JAVA=$java" >> "${GITHUB_ENV:?}"; fi
echo "mctest $v installed"

# the key goes to mctest on stdin, so it's in no command line; GitHub hides secrets in the log. The log can be
# public, so only errors are shown, never the license's name.
if [ -n "$key" ]; then
  rc=0
  out=$(printf '%s\n' "$key" | MCTEST_JAVA="${java:-${MCTEST_JAVA:-}}" "$dir/mctest/mctest" license activate 2>&1) || rc=$?
  if [ "$rc" -ne 0 ]; then
    printf '%s\n' "$out" | grep -v '^License:' >&2 || true
    exit "$rc"
  fi
  echo "License activated for this repository."
fi
