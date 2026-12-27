# Publication security audit

The publication tree was assembled from the current Swift sources, two local checks, SwiftPM manifest, shell scripts, application icon and Info.plist. Documentation was rewritten from the local project docs without session captures or personal paths.

The original workspace had no Git repository available for review. Its history remains unverified. Local diagnostics, including the process sample containing personal paths, were excluded along with logs, backup copies, screenshots, local settings, temporary files, and compiled bundles.

The clean tree, staged blobs, and first commit are checked locally for common credential formats, private key headers, credential assignments, authentication in URLs, personal paths, email addresses, and high-entropy literals. Binary resources are included in the byte scan and the configuration plist is checked for valid syntax. These checks do not prove the absence of arbitrary encoded secrets. The repository has no third-party package dependencies.

No hosted scanner was used. This initial audit was performed before adding the MIT license or configuring a remote.

## Verification

At initial preparation, the clean tree, index, and committed tree each contained 39 files. The local Python scan reported zero matches for the configured secret and personal-path rules and zero unexpected files in all three sets. No dedicated secret scanner was installed. The scan used the same allowlist and rules at each stage. The app built in a separate temporary directory, the local code signature verified, and the smoke check passed.

## Final pre-publication check

Gatekeeper was re-enabled. The v1.0.1 assets were downloaded from the private GitHub release and both SHA-256 checks passed. The DMG mounted successfully. Its app matched the ZIP contents. The system rejected the app in its execution assessment. The ZIP app did not launch when tested with a quarantine marker, and macOS showed that the current policy permits only App Store apps. Apple's distribution assessment separately flagged the ad hoc signature and missing notarization ticket. Gatekeeper remains enabled.

Gitleaks found no matches in the repository history, the downloaded app and its extracted binary strings, or the two v1.0.1 build logs. The logs contain generic runner paths. Git author and committer emails use a local placeholder address. The screenshots display hardware and live metric values without process names, account names, or personal paths. Their PNG metadata inspection found no identifying text. Only the intentionally published account handle is used for project attribution.

CI scans history and the checkout with redaction on push and pull request. The workflow token has read-only contents access. Checkout is pinned to a full commit and does not persist its token. The repository token defaults to read-only and cannot approve pull requests. The workflow does not use signing credentials or publish releases.

The repository remains private. Public binary distribution is pending a Developer ID–signed, notarized build and a successful launch test with Gatekeeper enabled.
