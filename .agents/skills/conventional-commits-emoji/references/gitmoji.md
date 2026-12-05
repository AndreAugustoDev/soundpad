# Specific gitmoji

More specific emoji for [conventional-commits-emoji](../SKILL.md). Use one instead of the primary emoji when it describes the change better.

- Descriptions are the official ones from [gitmoji.dev](https://gitmoji.dev).
- Types follow the Angular / `@commitlint/config-conventional` convention.
- When a row lists more than one type, see [Choosing the type](../SKILL.md#choosing-the-type) in SKILL.md.
- Synced with gitmoji on **2026-12-05**: 75 emoji, 11 primary in SKILL.md and 64 here. See [Keeping in sync](#keeping-in-sync).

| Emoji | Type | Description |
| --- | --- | --- |
| 💥 | any + `!` | Introduce breaking changes. |
| 🚑️ | `fix` | Critical hotfix. |
| 🩹 | `fix` | Simple fix for a non-critical issue. |
| 🚨 | `style` / `refactor` | Fix compiler / linter warnings. `style` for formatting only, `refactor` when code changes. |
| 🔒️ | `fix` | Fix security or privacy issues. |
| 💚 | `ci` | Fix CI Build. |
| ✏️ | `docs` / `fix` | Fix typos. `docs` in documentation or comments, `fix` in user-facing text. |
| 🥅 | `fix` | Catch errors. |
| 👽️ | `fix` | Update code due to external API changes. |
| 🦖 | `feat` / `fix` | Code that adds backwards compatibility. |
| 🔥 | `refactor` / `chore` | Remove code or files. |
| ⚰️ | `refactor` | Remove dead code. |
| 🗑️ | `refactor` | Deprecate code that needs to be cleaned up. |
| 🚚 | `refactor` | Move or rename resources (e.g.: files, paths, routes). |
| 🏗️ | `refactor` | Make architectural changes. |
| 🏷️ | `feat` / `refactor` | Add or update types. |
| 🧵 | `feat` / `perf` | Add or update code related to multithreading or concurrency. |
| 🦺 | `feat` | Add or update code related to validation. |
| 🛂 | `feat` / `fix` | Work on code related to authorization, roles and permissions. |
| 🚸 | `feat` | Improve user experience / usability. |
| ♿️ | `feat` | Improve accessibility. |
| 💄 | `feat` / `fix` | Add or update the UI and style files. Use the `ui` scope when it fits. |
| 💫 | `feat` / `fix` | Add or update animations and transitions. |
| 📱 | `feat` / `fix` | Work on responsive design. |
| 💬 | `feat` | Add or update text and literals. |
| 🌐 | `feat` | Internationalization and localization. |
| 👔 | `feat` | Add or update business logic. |
| 🔊 | `chore` | Add or update logs. |
| 🔇 | `chore` | Remove logs. |
| 📈 | `feat` / `chore` | Add or update analytics or track code. `chore` when users see no change. |
| 🚩 | `feat` | Add, update, or remove feature flags. |
| 🩺 | `feat` | Add or update healthcheck. |
| 🥚 | `feat` | Add or update an easter egg. |
| ✈️ | `feat` | Improve offline support. |
| 🔍️ | `feat` | Improve SEO. |
| 🗃️ | `feat` / `fix` | Perform database related changes. |
| 🍱 | `chore` | Add or update assets. |
| 💡 | `docs` | Add or update comments in source code. |
| 📄 | `docs` / `chore` | Add or update license. |
| 🧪 | `test` | Add a failing test. |
| 🤡 | `test` | Mock things. |
| 📸 | `test` | Add or update snapshots. |
| ⬆️ | `build` | Upgrade dependencies. |
| ⬇️ | `build` | Downgrade dependencies. |
| ➕ | `build` | Add a dependency. |
| ➖ | `build` | Remove a dependency. |
| 📌 | `build` | Pin dependencies to specific versions. |
| 🚀 | `ci` / `chore` | Deploy stuff. |
| 🧱 | `ci` / `chore` | Infrastructure related changes. |
| 🔖 | `chore` | Release / Version tags. |
| 🙈 | `chore` | Add or update a .gitignore file. |
| 🔐 | `chore` | Add or update secrets. Never commit the secret values themselves. |
| 🧑‍💻 | `chore` | Improve developer experience. |
| 🔨 | `chore` | Add or update development scripts. |
| 👥 | `chore` | Add or update contributor(s). |
| 💸 | `chore` | Add sponsorships or money related infrastructure. |
| 🌱 | `chore` | Add or update seed files. |
| 🔀 | `chore` | Merge branches. |
| 🎉 | `chore` | Begin a project. |
| ⚗️ | `chore` | Perform experiments. |
| 🧐 | `chore` | Data exploration/inspection. |
| 🚧 | `chore` | Work in progress. Avoid committing WIP; if unavoidable, use `🚧 chore: wip <topic>`. |
| 💩 | `refactor` / `chore` | Write bad code that needs to be improved. Avoid; prefer fixing it before committing. |
| 🍻 | `chore` | Write code drunkenly. Joke entry; do not use. |

Dependency emoji (⬆️ ⬇️ ➕ ➖ 📌) use the scope `deps`.

## Keeping in sync

The source of truth is [`gitmojis.json`](https://github.com/carloscuesta/gitmoji/blob/master/packages/gitmojis/src/gitmojis.json) in the gitmoji repository.

1. Fetch the raw list from `https://raw.githubusercontent.com/carloscuesta/gitmoji/master/packages/gitmojis/src/gitmojis.json`. Each entry has `emoji`, `code` and `description`.
2. Compare it, by the `emoji` character, with both tables: the primary emoji in [SKILL.md](../SKILL.md#emoji-and-types) and the table here. Compare the exact character: some emoji end with an invisible variation selector (`U+FE0F`), e.g. `⚡️`, `♻️`. Note:
   - emoji in gitmoji that are missing from both tables;
   - emoji in the tables that are no longer in gitmoji;
   - descriptions that differ from the official `description`.
3. Add each missing emoji to this table next to related rows, with a type picked by [Choosing the type](../SKILL.md#choosing-the-type).
4. Remove the emoji that left gitmoji, and update the descriptions that changed. Notes added after the official text (e.g. "Avoid; …") are kept.
5. Update the date and counts at the top of this file.
