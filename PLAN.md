# Goal version 2 decompilation milestones

- [R0](https://github.com/diegoami/opengoal2/issues/1) (started) — Reproduce the pinned input and load image. Independently validate the decoder, recover relocation entries and check the first three calls against a second loader.
- [R1](https://github.com/diegoami/opengoal2/issues/2) — Recover segmented control flow. Index far and near calls, aliases and runtime boundaries. Track evidence for each label.
- [R2](https://github.com/diegoami/opengoal2/issues/3) — Establish the data segment, record layouts, integer widths, calling conventions and random state. Test a representative record.
- [R3](https://github.com/diegoami/opengoal2/issues/4) — Compile one game routine. Compare register outputs and changed memory with original execution for typical and boundary inputs. Preserve the first mismatch.
- [R4](https://github.com/diegoami/opengoal2/issues/5) — Integrate recovered routines into a headless match step. Compare ordered random draws and state transitions for a fixed input.
- [R5](https://github.com/diegoami/opengoal2/issues/6) — Link match, team management, season and persistence paths. Verify save and resume with the exact edition.
- [R6](https://github.com/diegoami/opengoal2/issues/7) — Rebuild from a clean checkout and run held-out differential cases. Record coverage and known gaps before proposing a reference tag.

Keep discovered, named, compiled and differentially verified counts separate. A listing is insufficient for verification.
