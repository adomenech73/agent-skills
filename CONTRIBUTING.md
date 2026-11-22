# Contributing

1. Keep skill names lowercase kebab-case and identical to their directory names.
2. Keep `SKILL.md` concise and route detailed documentation to `references/`.
3. Put copy-ready static content in `assets/` and executable helpers in `scripts/`.
4. Record upstream version and update dates in `metadata.version`, `metadata.release_date`, `SKILLS_VERSIONS.md`, and `CHANGELOG.md`.
5. Cite first-party upstream sources in `references/sources.md`.
6. Summarize rather than copy large vendor documentation sections.
7. Do not add secrets, private paths, credentials, kubeconfigs, or machine-specific assumptions.
8. Run `python3 scripts/validate_all.py` before submitting changes.
9. Test commands and bundled assets against the recorded upstream version where practical.
