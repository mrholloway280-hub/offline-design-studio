# Release checklist

## Web release
- [x] Flutter analysis and widget tests pass on the latest verified run.
- [x] Production web build succeeds.
- [x] GitHub Pages deployment succeeds.
- [ ] Run manual browser checks on current Chrome, Safari and Firefox.
- [ ] Verify install prompt, offline reload and storage persistence on real devices.
- [x] Publish a privacy notice explaining local-only storage and browser storage limits (`PRIVACY.md`).

## Android release
- [x] CI release APK built and uploaded for sideload testing (debug-signed; not Play Store signed).
- [ ] Confirm final public app name and unique application ID.
- [ ] Generate and securely back up a private upload/release keystore.
- [ ] Configure signing through local untracked key.properties or GitHub Actions secrets.
- [ ] Build and test a signed Android App Bundle (AAB).
- [ ] Test import/export and file permissions on real Android devices.
- [ ] Complete Play Console listing, screenshots, content rating, data safety and policy declarations.

## iOS release
- [ ] Confirm final bundle identifier.
- [ ] Configure Apple Developer signing, certificates and provisioning profiles.
- [ ] Build a signed archive on macOS.
- [ ] Test on physical iPhone and iPad.
- [ ] Complete App Store Connect listing, privacy details and review requirements.

## Windows release
- [x] CI Windows release executable built and packaged as a ZIP.
- [ ] Confirm final executable/product metadata.
- [ ] Test the packaged release on a clean Windows 10/11 machine.
- [ ] Decide on installer/MSIX packaging and code signing.
- [ ] Verify import/export dialogs and local storage on a clean install.

## Product QA
- [ ] Test every editing action on touch and mouse.
- [ ] Test undo/redo after each layer type and effect.
- [ ] Test large image imports and storage-quota failures.
- [ ] Test JSON project import/export round trips.
- [ ] Verify PNG exports are clean, full-resolution and do not include editor selection handles.
- [ ] Verify SVG output in multiple vector viewers.
- [ ] Add accessibility labels and keyboard shortcuts.
- [ ] Add crash/error reporting only after a privacy policy and consent model are defined.

## Known product boundaries
- Projects are local to each device/browser. There is no login, cloud sync, collaboration or remote backup.
- Native store releases cannot be signed without the owner's signing credentials and developer accounts.
- Automated builds do not replace hands-on QA on physical devices.
