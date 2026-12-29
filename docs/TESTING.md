# Mac acceptance checklist

Record the build SHA, OS, CPU and display scaling. The CI runner is not a substitute for testing on physical Macs.

- [ ] Verify the downloaded disk image and app signature. Record Gatekeeper's result without weakening security settings.
- [ ] Launch on macOS 13 and a current macOS, on Apple silicon and Intel. Check light/dark appearance, sidebar, VoiceOver and keyboard navigation.
- [ ] Test Finder import, image paste, camera orientation, transparent PNG, selection, zoom, eraser, rotation, outline, undo and trim.
- [ ] Verify click point alignment on 1× and 2× displays, including displays with negative coordinates.
- [ ] Confirm saves, favorites, role assignments and exports survive relaunch. Check both directions of Windows/Linux package exchange.
- [ ] Check Finder, Safari and text cursors. Test held GIF timing and button release, Mission Control, full screen, sleep/wake and multiple displays.
- [ ] Verify clicks reach the foreground app, Stop and quit remove the overlay, and no global pointer settings change. Confirm no permission prompts for screen capture, Accessibility or keyboard monitoring.
- [ ] Try corrupt or oversized files and verify earlier artwork is preserved. Uninstall and reinstall without erasing the library.
