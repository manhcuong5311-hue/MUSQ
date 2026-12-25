# Release

How 1.8 (5) was made on 2026-12-25. Upload and submission each need the owner's yes.

1. Raise `CURRENT_PROJECT_VERSION` in `GymWorkout.xcodeproj/project.pbxproj` (four places); a new version also `MARKETING_VERSION`.
2. `export WORK=<scratch folder>` (8 GB free at least), then `zsh Tools/release/release.sh copy`: only `FaultPoses.swift` and
   `SampleData.swift` may differ from the repo. After any later fix in the app: `copy` again before the archive.
3. **Update test, before the archive goes up.** Install the store version (`git archive` of its commit) with weeks of test data on a
   simulator, install the new build over it, compare the files in the app's Documents and Application Support before and after, and look at Today and
   Train. 2026-12-25 this found old hand-set training dates coming back after the update; no other check had.
   Kit in `update-test/`: `Seed17.swift.txt` fills 1.7 with eight weeks of data (how to call it is at its top; for a later store version
   adapt it to that version's types), `expect.md` says what must still be there, `compare.py` compares the files.
4. `release.sh archive` in the background (10 to 25 minutes, longer while Blender renders; never two xcodebuilds at once), then `release.sh check`.
5. Store texts: `~/Desktop/MUSQ_AppStore_5_ngon_ngu/<lang>.md` is the source of the 12 pages. Compare every field with the page by SHA-256
   after a reload. Pictures: `Tools/store-screenshots/README.md`.
6. `release.sh upload`. dSYM warnings for the Firebase, Google and gRPC frameworks are normal. Apple then processes the build for some minutes
   (App Store Connect › TestFlight › Build Uploads: "Processing" → "Complete").
7. Version page: delete the old build's row, Add Build, choose the new one, Save, reload, read it back.
8. Add for Review → Draft Submission → Submit for Review → the page says "Waiting for Review".
   "Unable to Add for Review" on 2026-12-25: a new language page had no Privacy Policy URL (App Privacy › Privacy Policy › Edit, one address per
   language; Save lights up only after a real keystroke in the field).
