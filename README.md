# Point Drop for Mac

<img src="packaging/Icon.png" width="84" alt="Point Drop">

Turn a photo, screenshot or drawing into a cursor. Cut around the subject, choose the click point and try it across your desktop. Hold the mouse button to switch to a second image or play a sequence.

[![Mac build](https://github.com/sugarbear91/PointDrop-macOS/actions/workflows/mac.yml/badge.svg)](https://github.com/sugarbear91/PointDrop-macOS/actions/workflows/mac.yml)
[MIT license](LICENSE) · [Guide](docs/GUIDE.md) · [Security](SECURITY.md) · [Windows](https://github.com/sugarbear91/PointDrop-Windows) · [Linux](https://github.com/sugarbear91/PointDrop)

## Install the Mac beta

**[Mac beta downloads](https://github.com/sugarbear91/PointDrop-macOS/releases)** · First disk image in testing.

macOS 13 Ventura or later · Apple silicon and Intel · [All releases and checksums](https://github.com/sugarbear91/PointDrop-macOS/releases)

[Verify the download](docs/RELEASING.md#verify-the-beta), open the disk image and drag Point Drop to Applications. No account is needed to download. The app works offline.

**Early beta.** The automated release workflow requires an ad hoc signature and GitHub build provenance. It has no Apple Developer ID or notarization. Gatekeeper may block it. Leave macOS protections enabled and [build from reviewed source](docs/RELEASING.md) or wait for a notarized release. Testing on physical Macs is pending.

## Try it in a minute

1. Drag a photo onto **Create**. Crop around the face. Pick **Outline**, click around the edges and finish the outline.
2. Choose 48 px. Pick **Click point**, mark the tip and save.
3. In **Cursor Roles**, choose your saved cursor for **Normal**, then **Apply Roles**. Minimize the editor to keep the overlay active.
4. Choose **Stop Overlay** or quit Point Drop to remove it.

**How macOS works.** The app draws a click-through image at the pointer. The system cursor remains visible. Some shapes fall back to Normal. Secure windows, games and full-screen spaces may hide the overlay. Point Drop leaves system cursor files and macOS security settings alone.

| What you want | Where to go |
| --- | --- |
| Clean up a detailed photo | Pinch to zoom, Pan, Erase and ⌘Z |
| Keep two revisions | My Cursors → Edit → Save Copy |
| Two images for released and held states | Reactive → Released and Held → Use Only This → Start Reactive |
| Import Windows or Linux artwork | ⌘O → .pdrop, .pdropset or .pdropanime |
| Share artwork | Export PNG or CUR in Create, or export editable packages from My Cursors |

## For testers and developers

- [Offline guide, storage and removal](docs/GUIDE.md) and [desktop acceptance checklist](docs/TESTING.md)
- [Build, verification and signing](docs/RELEASING.md) and [beta notes](docs/BETA.md)
- [Report an issue](https://github.com/sugarbear91/PointDrop-macOS/issues/new/choose) or [report vulnerabilities privately](SECURITY.md)
- [Contribution guide](CONTRIBUTING.md) and [community expectations](CODE_OF_CONDUCT.md)

## Open source, official downloads

Point Drop is free under the [MIT license](LICENSE). Download, fork and modify your own copy. Public access grants no permission to change the official source. Get official builds from this repository's [Releases](https://github.com/sugarbear91/PointDrop-macOS/releases). No personal collection is bundled.
