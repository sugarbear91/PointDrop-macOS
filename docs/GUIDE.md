# Point Drop for Mac

## Make a pointer

1. Open a file with ⌘O, drag an image from Finder onto Create, or paste a copied image with ⇧⌘V. Save your current work before opening another image.
2. Drag a rectangle with Crop and click Apply Crop. Use Rotate to turn the image clockwise. Pinch or use the zoom slider, then use Pan to reposition. Fit resets the view.
3. With Outline selected, click around the subject and choose Finish Outline. Use Erase to brush away remaining pixels. Trim removes transparent borders. ⌘Z undoes a point or an edit. Changing tools clears unfinished selections.
4. Choose 16–256 pixels. The two preview backgrounds show how the edges read. Select Click point and place the yellow marker on the tip. It determines where the image sits relative to the real mouse coordinates.
5. Give it a name and press ⌘S. Editing a saved item updates that item and keeps assignments. Save Copy makes a new cursor. In My Cursors, search, favorite, edit, delete or export your designs.

## Use it on the desktop

In Cursor Roles, assign Normal and click Apply Roles. Move the mouse outside the editor. Closing the editor keeps Point Drop running. Use the cursor icon in the menu bar to reopen the editor, stop the overlay or quit. Use Stop Overlay, ⇧⌘K while Point Drop is active, or quit with ⌘Q. The overlay never changes Apple's cursor files. Quitting removes it without a restore tool.

The eraser shows its diameter with a dark and light ring. The floating artwork ignores clicks. The app samples cursor appearance to recognize Normal, Link, Text, Grab, Grabbing, Precision, Unavailable, Copy and horizontal and vertical resize. Recognition can vary with display scale, custom applications and OS updates. Unknown shapes use Normal. Other roles are retained for portable exchange. Full-screen apps, secure screens, games and higher-level windows may obscure the artwork. Point sizes can differ from physical pixels on Retina displays.

## Reactive cursors

Save two images. In Reactive, choose a released cursor up to 96 px and a held cursor. Click Use Only This for a single held frame, or append more cursors, images or an animated GIF. Change frame delays (25–2,000 ms), order and playback speed (25–200%). Select Normal and up to three other roles, then Start Reactive. Hold the primary mouse button and release it. Short clicks may be missed. Restart playback to pick up changes.

## Exchange and backup

- Export PNG or Windows CUR from Create. CUR includes the click point. PNG contains the rendered artwork only.
- Export a saved cursor as .pdrop or all saved artwork and assignments as .pdropset. The cross-platform export limit is 500 editable cursors per collection. Larger libraries can still export individual cursors. Existing assignments win on import.
- Export .pdropanime separately for the released image, frames, speed and reactive roles. Importing an animation asks before replacing an existing sequence.
- Open or import a package with ⌘O. Imports never start the overlay. Packages include editable image pixels. Check them before sharing.

Image imports are limited to 20 megapixels. Master images fit within 1600 × 1600. Packages are read in memory with limits of 100 MB per collection, 64 megapixels across package images and 20 MB per animation. No archive paths are extracted to disk.

## Storage and removal

Your library is stored in the app sandbox under ~/Library/Containers/io.github.sugarbear91.PointDrop/Data/Library/Application Support/PointDrop/Library.plist. Finder may show the container as Point Drop. Export backups before changing Macs. If the library cannot be decoded, the app leaves it in place and blocks saving. Quit and back up that file before attempting recovery. To uninstall, quit and move Point Drop.app to the Trash. Keep the container if you intend to reinstall.

Point Drop hides the native pointer over its own editor while the overlay is visible. Other apps can still show the system cursor alongside the artwork. Quit Point Drop to end the session.
