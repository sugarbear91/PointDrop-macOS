# Security policy

Report a vulnerability privately through [GitHub Security Advisories](https://github.com/sugarbear91/PointDrop-macOS/security/advisories/new). Include macOS version, processor type, Point Drop version, expected behavior and minimal reproduction instructions. Remove personal artwork, credentials and identifying data.

The current beta series is the supported development line. Point Drop uses App Sandbox, hardened runtime and user-selected file access. It does not install a system extension, use private cursor APIs, request administrator privileges, upload artwork, capture the screen or record keystrokes. The desktop overlay reads mouse position, cursor appearance and (in reactive mode) button state while active. Those samples are not persisted.

A release attestation ties the DMG to its build workflow. It cannot certify that the software is bug-free. The first beta is locally signed with an ad hoc identity. It has no Apple Developer ID or notarization ticket. If Gatekeeper blocks it, leave protections enabled and build from reviewed source or wait for a notarized build.

Only use the official Releases page. Verify the SHA-256 manifest and signed build provenance as described in the release guide. Never send anyone your signing key, Apple credentials, recovery codes or keychain profile.
