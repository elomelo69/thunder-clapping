# AGENTS.md — Thunder Clapping development workflow

These rules apply to every development phase in this repository. Follow them automatically;
do not ask for confirmation before the routine steps below. `main` is released work only —
phase branches are where development happens.

## 1. Branch per phase

- Start every major phase on its own branch, created from the previous phase branch
  (never from `main`): `phase-<n>/<short-topic>`, e.g. `phase-6/guild-adventure`.
- Never develop directly on `main` or `master`.
- Never merge a phase branch into `main`, and never rebase, amend or force-push a branch
  that has been published, without the maintainer's explicit permission.

## 2. Implementation and compilation

- Finish the phase's implementation before wrapping up; do not commit a half-built system.
- Resolve all compilation/parse errors. The editor and the test runner must point at this
  project directory (the repository root holding `project.godot`).
- Verify with a clean import when the script cache is in doubt:
  `./.tools/Godot_v4.7.2-stable_win64_console.exe --headless --path . --import`

## 3. Tests and launch verification

- Run the full automated suite and require zero failures:
  `./.tools/Godot_v4.7.2-stable_win64_console.exe --headless --path . res://tests/test_runner.tscn`
  Expect `RESULT: PASS` and a 0 exit status; the check count must never regress.
- Add regression checks for new behaviour in the same suite.
- Verify the game actually launches, not just that tests pass:
  `./.tools/Godot_v4.7.2-stable_win64_console.exe --headless --path . --quit-after 240`
  and a windowed run of the main scene when rendering matters.
- The suite includes input-driven opening coverage (stage `phase72`): it presses the real
  `move_*` actions and follows Talukdar to the village. Do not replace it with direct state
  changes when touching the intro, the escort or enemy aggression.
- Frame pacing can be sampled with the windowed probe:
  `./.tools/Godot_v4.7.2-stable_win64_console.exe --path . res://src/world/world.tscn -- --perf-probe`
  Record the machine and window size with the result.
- If any test or launch check fails, repair the cause before committing. Never suppress
  warnings, weaken assertions or delete working features to make the suite green.

## 4. Documentation

- Update, in the same phase branch: `README.md`, `ROADMAP.md`, `GAME_DESIGN.md`,
  `DEVELOPMENT_REPORT.md`, `TEST_REPORT.md` and `ASSET_LICENSES.md` (and screenshots under
  `docs/screenshots/` when the phase changes what the player sees).
- Repair phases also keep `FULL_GAME_AUDIT.md`, `BUG_TRACKER.md`, `E2E_TEST_REPORT.md`,
  `PERFORMANCE_REPORT.md` and `MANUAL_PLAYTEST_CHECKLIST.md` current, with honest gaps.
- Report honestly: list what was verified and what was not, including checks that could not
  be run and features that remain unhand-tested.

## 5. Commit

- Commit all verified changes on the phase branch with a descriptive message: a short
  imperative summary line plus, where useful, a body explaining what and why.
- Check `git status` before committing and keep unrelated files out of the commit.

## 6. Push and verify the remote

- Push the current phase branch to `origin` (set upstream on first push):
  `git push -u origin <branch>`
- Then confirm the remote matches local HEAD:
  `git ls-remote origin refs/heads/<branch>` must print the same hash as `git rev-parse HEAD`.
- Push new phase branches and updates to existing phase branches. Never force-push.

## 7. Never publish

- No credentials, tokens, API keys, `.env` files or save data.
- No temporary or generated files: `.godot/` (import cache), `.tools/` (local Godot
  binaries, logs, screenshots), `tools/__pycache__/`, `*.pyc`, `.DS_Store`.
  These are already listed in `.gitignore` — keep them there.
- No build output, editor backups (`*.bak`, `*~`) or scratch scripts.

## 8. Final report for each phase

End every phase report with:

- the branch name,
- the commit hash,
- the GitHub URL for the branch, e.g.
  `https://github.com/elomelo69/thunder-clapping/tree/<branch>`,
- the test result line (check count and failures),
- confirmation that `main` was left untouched and that nothing was merged.
