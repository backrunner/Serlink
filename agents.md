# Agent Instructions

## Commit Convention

Use Conventional Commits for every commit.

Format:

```text
<type>(<scope>): <summary>
```

Rules:

- Use a lowercase type such as `feat`, `fix`, `docs`, `test`, `refactor`, `chore`, `build`, `ci`, `perf`, or `style`.
- Include a short lowercase scope that matches the area changed, such as `hosts`, `workspace`, `l10n`, `terminal`, or `vault`.
- Write the summary in English, imperative mood, and keep it concise.
- Do not end the summary with a period.
- Examples: `feat(hosts): make display name optional`, `fix(workspace): stabilize vault loading states`.

## Schema Versioning

- Only bump remote sync/vault data schema versions for incompatible breaking changes that older apps cannot safely read, preserve, merge, or write back.
- Do not bump remote sync/vault data schema versions for compatible changes such as optional JSON fields, ignorable records, or fields that can be defaulted when absent.
- Local Drift database schema migrations are separate; see `docs/development_schema_versioning.md` before changing version constants.

## UI copy and selection

- Do not use middle dots, bullets, or similar dot characters to separate UI labels, status, metadata, actions, or hints. This applies to all locales, interpolated strings, tooltips, and the website demo.
- Prefer a short sentence for guidance, separate lines or spacing for independent fields, and locale-appropriate punctuation for short lists. Use `l10n.joinMetadata` for inline lists in Flutter. Preserve user input, names, addresses, paths, terminal output, and password masking.
- For large collections, show the selection in the form and offer a bounded, searchable, lazily built list of candidates. If order affects behavior, show it explicitly and let users change it without removing and re-adding items.
- Follow the ongoing conventions in `docs/ui_review.md` and check narrow screens, large text, and all supported locales.
