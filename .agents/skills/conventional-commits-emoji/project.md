# Soundpad project rules for commits

These rules extend and override the generic [SKILL.md](SKILL.md) next to this file. Anything not covered here follows SKILL.md, the emoji reference in [references/gitmoji.md](references/gitmoji.md), and [AGENTS.md](../../../AGENTS.md).

## Language and format

- Commit messages are written in **English** (`AGENTS.md` §4.1), using the default header `<emoji> <type>(<scope>)!: <subject>` with the Unicode emoji first.
- There is no commit tooling (commitlint, hooks) in this repository, so SKILL.md's format is the only check. Keep headers within 72 characters.
- Branches: the repository has no naming convention yet, so use SKILL.md's default (`<type>/<description>`, e.g. `feat/global-search`).

## Scopes

Use the module or area the change touches:

| Scope | Covers |
| --- | --- |
| `app` | `lib/ui/app.dart`, `lib/ui/home/view_model/`, `lib/ui/home/widgets/home_screen.dart`, `lib/ui/pad_menu/`: app root, main window state, sync timer, in-app shortcuts, `PadAction`s, pad menu and dialogs |
| `audio` | `lib/data/services/audio/`, `lib/data/repositories/playback/`: the libmpv players, output and monitor, volume, mute, position ticks |
| `i18n` | `lib/ui/core/localization/`, `slang.yaml`, `locales/`: language detection and translations |
| `ui` | `lib/ui/core/widgets/`, the other `lib/ui/home/widgets/`: pads, panels, grid sizing, drawn icons, marquee |
| `theme` | `lib/ui/core/themes/`: palettes, pad colors, radii, fonts, `ThemeData` |
| `covers` | `lib/data/repositories/library/covers.dart`: setting a pad's image from a file or URL |
| `folders` | `lib/data/services/folders.dart`: the default sounds folder, opening it in the file manager |
| `hotkeys` | `lib/domain/models/shortcut.dart`, `lib/data/services/hotkeys/`, `lib/data/repositories/shortcuts/`: system-wide shortcuts and `shortcuts.yml` |
| `rename` | `lib/data/repositories/library/rename.dart`: renaming a sound and its covers |
| `relocate` | `lib/data/repositories/library/relocate.dart`: moving the library to another folder |
| `scanner` | `lib/data/services/library_scanner.dart`: disk scanning, cover pairing |
| `model` | `lib/domain/models/`: `SoundItem`, `CategoryTab`, name rules |
| `prefs` | `lib/data/services/preferences.dart`: saved language, theme, output device, monitoring and library folder |
| `settings` | `lib/ui/settings/`: the settings view model and screen |
| `utils` | `lib/utils/`: formatting, file system failures, the log file |
| `main` | `lib/main.dart`, `lib/config/`: bootstrap, logging, building the dependencies |
| `windows` / `linux` / `macos` | The platform runners: window title, size, icons |
| `deps` | Dependency changes in `pubspec.yaml` / `pubspec.lock` |
| `tooling` | `analysis_options.yaml`, `devtools_options.yaml`, `.editorconfig` |
| `git` | `.gitignore`, `.gitattributes` |
| `agents` | `AGENTS.md` and the skills under `.agents/` |

- A user-facing feature usually touches `app` plus one lower module (e.g. `audio` exposes a method, `app` wires a button). Use the scope where the behavior lives from the user's point of view, usually `app` or `ui`, and keep it as **one** commit.
- Omit the scope when a change spans several unrelated areas.

## Choosing type and emoji here

SKILL.md's [Choosing the type](SKILL.md#choosing-the-type) applies. Cases specific to this codebase:

| Change | Commit |
| --- | --- |
| New visible widget, panel, shortcut or pad layer | `✨ feat(app)` / `💄 feat(ui)` |
| Wrong colors, layout, clipping or truncation | `💄 fix(ui)` |
| Better keyboard or mouse flow (focus, cursor, confirmations) | `🚸 feat(app)` |
| `Semantics`, tooltips, contrast | `♿️ feat(ui)` |
| Error that now reaches the status bar instead of being lost | `🥅 fix(<scope>)` |
| Migration to a new Flutter / material_ui / media_kit / nativeapi API, deprecation removal | `👽️ fix(<scope>)`, or `♻️ refactor` when behavior is unchanged |
| Dependency bump | `⬆️ build(deps)`; include the API migration in the **same** commit when the build breaks without it |
| Fewer rebuilds, tickers or directory listings | `⚡️ perf(<scope>)` |
| Logging added or reworded | `🔊 chore(<scope>)` |
| Analyzer issues fixed by changing code | `🚨 refactor(<scope>)` |
| `dart format` only | `🎨 style` |
| Runner changes (window size, title, icons) | `🔧 chore(windows)` / `💄 feat(<platform>)` when users see it |
| `.gitignore` / `.gitattributes` | `🙈 chore(git)` / `🔧 chore(git)` |
| `analysis_options.yaml`, `.editorconfig` | `🔧 chore(tooling)` |
| `AGENTS.md` only | `📝 docs(agents)` |
| Commit skill or `project.md` | `🔧 chore(agents)` |
| Tests only | `✅ test(<scope>)` |
| Release: changelog section and pubspec `version` | `🔖 chore(release): <version>` |
| `.github/workflows/` | `👷 ci` |

`💄` never goes with `style` here: `style` is only for formatting with no change in behavior.

## Required checks (workflow step 2)

| Files changed | Run |
| --- | --- |
| Any `.dart` file (also under `testing/`), `pubspec.yaml`, `pubspec.lock`, `analysis_options.yaml`, `slang.yaml`, `locales/*.i18n.json` | `dart format --output=none --set-exit-if-changed .`, `flutter analyze` with **no** issues, and `flutter test` (`AGENTS.md` §6) |
| Anything under `lib/ui/`, a runner, or anything visible | Also run the app (`flutter run -d windows`, `linux` or `macos`, from the repository root) and look at the change in **both light and dark themes** |
| Only `*.md`, `.agents/`, `.gitignore`, `.gitattributes` | No Flutter checks, except `flutter test test/changelog_test.dart` when `CHANGELOG.md` changes. For git files, confirm with `git check-ignore -v <path>` / `git check-attr -a <path>` |

- Before committing a Dart change, also walk the rest of the `AGENTS.md` §6 checklist (no unchecked `!`, no silently ignored errors, mutations through `PadAction`s, English doc comments on new public members) and mention any item you could not verify in the summary to the user.

## Keep AGENTS.md in step

`AGENTS.md` documents APIs, module responsibilities, constants, shortcuts and rebuild rules. When a code change makes any of it wrong (a renamed method, a new shortcut, a new `PadAction`, a dependency bump), update `AGENTS.md` **in the same commit** as the code. A separate `📝 docs(agents)` commit is only for documentation that changes on its own.

## Keep CHANGELOG.md in step

A commit that users notice (`feat`, `fix`, or a breaking `!`) adds its line under `## [Unreleased]` in `CHANGELOG.md` **in the same commit**, in the Keep a Changelog section of its kind (Added, Changed, Deprecated, Removed, Fixed, Security), worded for users rather than copied from the header. Other types leave the changelog alone. A release is its own commit, `🔖 chore(release): <version>`, which moves Unreleased into the new version's section and sets `version` in `pubspec.yaml` (see `CONTRIBUTING.md`, Releasing).

## Splitting

Split along the scopes above. In this repository that usually means separate commits for:

1. dependency bumps (with their required API migration);
2. each user-facing feature or fix;
3. pure refactors or `dart format` runs, so the diff of a feature stays readable;
4. tooling, git and agent files.

## Always commit / never commit

- **Commit** `pubspec.lock`: this is an application, so the lock file pins the build.
- **Never commit** `sounds/` (local third-party audio and cover images; ignored, do not force-add it), `build/`, `.dart_tool/`, `*.log`, `.claude/worktrees/`, `.claude/settings.local.json`, or binaries (`*.exe`, `*.dll`, `*.pdb`).
- If an audio or image file shows up outside `sounds/` (other than the runner icons), ask before staging it (`git status --untracked-files=all` lists the files inside new folders).

## Examples from this codebase

```text
🎉 chore: initialize soundpad
🍱 chore(assets): add the Inter font
✨ feat(scanner): discover categories and pair covers with sounds
✨ feat(audio): play sounds through media_kit
🌐 feat(i18n): add English and Portuguese, saved with the theme
💄 feat(ui): draw square pads, the sidebar and bottom bars
⚡️ perf(scanner): read each category directory once per sync
🚸 feat(app): confirm before deleting a sound file
🥅 fix(app): show failed deletes in the status bar
👽️ fix(app): import material_ui instead of flutter/material
🙈 chore(git): ignore local sound library
📝 docs(agents): document Flutter 3.50 and media_kit 1.2 API notes
🔖 chore(release): 0.2.0
```
