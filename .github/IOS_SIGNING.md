# Signed IPA setup

The workflow builds a simulator app on every push. To export a device-installable IPA, set up Apple signing in the GitHub repository:

1. In Apple Developer, register the app's explicit bundle ID and enable the MusicKit App Service. The default bundle ID is `com.organizationName.Aural-Music`; if you use another one, set the `IOS_BUNDLE_IDENTIFIER` Actions variable to the same value.
2. Create an Apple Distribution certificate and an Ad Hoc provisioning profile for that bundle ID. Include the devices that should be able to install the IPA.
3. In GitHub, open Settings → Secrets and variables → Actions. Add these repository secrets: `IOS_CERTIFICATE_BASE64` (base64-encoded `.p12`), `IOS_CERTIFICATE_PASSWORD`, `IOS_PROVISIONING_PROFILE_BASE64` (base64-encoded `.mobileprovision`), and `IOS_TEAM_ID`.
4. Add the repository variable `ENABLE_SIGNED_IPA` with value `true`. Optionally add `IOS_BUNDLE_IDENTIFIER` if using a bundle ID other than the project default.
5. Run the “Build Aural for iOS” workflow. Download the signed IPA from its `aural-music-ipa` artifact. Push a `v*` tag to also publish it as a GitHub Release asset.

Keep certificate and provisioning-profile data in GitHub Actions secrets; never commit them. An Ad Hoc IPA installs only on devices included in its provisioning profile.