# Build and release

Use a clean checkout on a Mac with full Xcode, macOS SDK, the Swift compiler and command-line tools. Run `bash packaging/build.sh`. The app uses SwiftUI, AppKit, Quartz, Core Image, Image I/O and the system zlib. There are no package downloads, background agents or bundled Python runtime. The build runs tests against synthetic packages produced by the Windows implementation, compiles for arm64 and x86_64, combines both slices, signs the sandboxed app with hardened runtime, and creates a read-only compressed DMG, BUILDINFO and SHA256SUMS in out/.

The CI test build uses ad hoc codesigning. The public beta is for evaluation. This signature does not establish a trusted Apple publisher. Do not remove quarantine or disable Gatekeeper. For a trusted distribution, use an Apple Developer ID Application identity in your login keychain and a notarytool keychain profile. Run the following on a trusted Mac with those credentials already configured.

```bash
DEVELOPER_ID="Developer ID Application: NAME (TEAMID)" NOTARY_PROFILE="PROFILE" bash packaging/build.sh
```

This path timestamps the app, signs the disk image, submits it to Apple, staples the accepted ticket to the DMG and validates it. Keep credentials out of the repository. Do not reuse the ad hoc build's attestations for a newly signed file. The automated beta workflow does not have your Developer ID. A notarized release needs a separately configured protected signing environment and a fresh attestation for the final bytes.

## Verify the beta

Use a current GitHub CLI. Download the three release assets into an empty folder. Check the source commit against the target of the release tag. Run these commands from that folder.

```bash
shasum -a 256 -c SHA256SUMS.txt
gh attestation verify PointDrop-macOS-0.1.0-beta.2-universal.dmg --repo sugarbear91/PointDrop-macOS --signer-workflow sugarbear91/PointDrop-macOS/.github/workflows/mac.yml --source-ref refs/heads/main --source-digest "$(awk '/^Source commit:/{print $3}' BUILDINFO.txt)" --deny-self-hosted-runners
```

Stop on failure. The attestation verifies the build origin and bytes. Check release notes for the level of desktop testing and Apple signing.

## Maintainer workflow

Set the version consistently in the build script, Info.plist, README, workflow and notes. Run the desktop checklist before calling any build stable. A main push with the exact configured release message runs the prerelease job after the build and attestation jobs. Ordinary pushes and pull requests cannot publish a release through that job. The publisher verifies the files from the same run and refuses to replace an existing release or tag. Use a new version for fixes.
