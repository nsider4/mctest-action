# mctest-action

Installs [mctest](https://github.com/nsider4/mctest-releases), the Minecraft plugin tester, in a GitHub Actions job
and activates your license for the repo.

You don't normally write this by hand: `mctest init-ci` in your plugin's repo writes a workflow that uses it.

```yaml
- uses: nsider4/mctest-action@<commit> # v1
  with:
    version: "0.6.0"
    sha256: "<the release's sha256>"
    license: ${{ secrets.MCTEST_LICENSE }}
```

- **version** and **sha256** pin one mctest release. The download from
  [nsider4/mctest-releases](https://github.com/nsider4/mctest-releases/releases) is checked against the sha256
  before anything from it runs; a download that doesn't match is refused.
- **license** is your license key. Add it to your repo once, under *Settings → Secrets and variables → Actions*, as
  `MCTEST_LICENSE` (or `gh secret set MCTEST_LICENSE`). GitHub encrypts it, never shows it again, hides it in logs and
  doesn't give it to pull requests from forks. Leave `license` out of jobs that only build or merge reports.

The repo counts as one of your license's 5 CI repos, however many jobs or runners it uses. The runs use your
repo's Actions minutes.

## What it does

`get-mctest.sh` is the whole action:

1. checks that the version and sha256 look right;
2. downloads `mctest-<version>.tar.gz` from nsider4/mctest-releases and compares its sha256;
3. unpacks it and puts `mctest` on the job's PATH, with GitHub's Java 21;
4. given a license key, runs `mctest license activate`, with the key on stdin.

The license check sends only the key and the repo's id to mctest's license service. Your plugin, tests and results
stay in your workflow.
