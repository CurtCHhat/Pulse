# Publication security audit

The publication tree was assembled from the current Swift sources, two local checks, SwiftPM manifest, shell scripts, application icon and Info.plist. Documentation was rewritten from the local project docs without session captures or personal paths.

The original workspace had no Git repository available for review. Its history remains unverified. Local diagnostics, including the process sample containing personal paths, were excluded along with logs, backup copies, screenshots, local settings, temporary files, and compiled bundles.

The clean tree, staged blobs, and first commit are checked locally for common credential formats, private key headers, credential assignments, authentication in URLs, personal paths, email addresses, and high-entropy literals. Binary resources are included in the byte scan and the configuration plist is checked for valid syntax. These checks do not prove the absence of arbitrary encoded secrets. The repository has no third-party package dependencies.

No hosted scanner was used. This initial audit was performed before adding the MIT license or configuring a remote.

## Verification

At initial preparation, the clean tree, index, and committed tree each contained 39 files. The local Python scan reported zero matches for the configured secret and personal-path rules and zero unexpected files in all three sets. No dedicated secret scanner was installed. The scan used the same allowlist and rules at each stage. The app built in a separate temporary directory, the local code signature verified, and the smoke check passed.
