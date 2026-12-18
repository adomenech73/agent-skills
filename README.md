# Agent Skills

Reusable GitHub Copilot Agent Skills for local development and cloud-native operations.

## Available Skills

| Skill | Purpose | Upstream baseline |
|---|---|---|
| [`kind`](kind/SKILL.md) | Create, configure, and troubleshoot local Kubernetes clusters with kind | 0.33.0 |
| [`granian`](granian/SKILL.md) | Run and tune Granian ASGI, RSGI, and WSGI servers | 2.8.9 |
| [`pgroll`](pgroll/SKILL.md) | Design zero-downtime, reversible PostgreSQL migrations | 0.16.3 |
| [`pglogical`](pglogical/SKILL.md) | Install and troubleshoot pglogical on Azure PostgreSQL Flexible Server | 2.4.6 |
| [`rustfs`](rustfs/SKILL.md) | Deploy and operate RustFS, including a local Kind workflow | 1.0.6 |

## Install for Your User

Clone the repository once, then register the directory with Copilot CLI:

```bash
git clone https://github.com/OWNER/agent-skills.git
copilot skill add ./agent-skills
copilot skill list
```

The directory form loads each skill together with its `references/`, `assets/`, and `scripts/`. Copilot discovers skills from project `.github/skills/`, `.agents/skills/`, or `.claude/skills/`, personal `~/.copilot/skills/` or `~/.agents/skills/`, installed plugins, and custom directories registered with `copilot skill add`.

To update a cloned installation:

```bash
git -C agent-skills pull
copilot skill list
```

Run `/skills reload` inside an existing Copilot session after updating if needed.

## Install in One Project

To vendor a complete skill bundle into a project, copy the complete skill directory, not only `SKILL.md`:

```bash
mkdir -p .github/skills
cp -R /path/to/agent-skills/kind .github/skills/kind
```

Commit the copied directory with the target project so every contributor receives the same references and assets.

`copilot skill add --project ./kind/SKILL.md` installs a single materialized `SKILL.md`; prefer copying the complete directory when the skill has references or assets.

## Validation

Each skill follows the Agent Skills format and has a matching directory/frontmatter name:

```bash
python3 /path/to/skill-master/scripts/quick_validate_skill.py kind
python3 /path/to/skill-master/scripts/quick_validate_skill.py granian
python3 /path/to/skill-master/scripts/quick_validate_skill.py pgroll
python3 /path/to/skill-master/scripts/quick_validate_skill.py pglogical
python3 /path/to/skill-master/scripts/quick_validate_skill.py rustfs
```

The repository also includes a self-contained validator:

```bash
python3 scripts/validate_all.py
```

The validator recursively checks every bundled skill file for broken local links,
mutable `@latest` installs, broad Azure administrative grants, credential-like
connection strings/password clauses, retained ingestion plans, valid JSON, and
shell syntax. Every `SKILL.md` must define an explicit read-only-by-default agent
execution policy.

## Updating a Skill

1. Pin and record the upstream version in `metadata.version` and `metadata.release_date`.
2. Update `SKILL.md` and the focused files under `references/`.
3. Put copy-ready static files in `assets/` and executable validation/helpers in `scripts/`.
4. Run `python3 scripts/validate_all.py`.
5. Update `SKILLS_VERSIONS.md` and `CHANGELOG.md`.
6. Tag a repository release when the change is ready to consume.

## Security

Do not commit credentials, kubeconfigs, cloud tokens, TLS private keys, or connection URLs. Assets intentionally contain examples and local-only defaults; review them before use.

## License

This repository is licensed under the [MIT License](LICENSE). Upstream product licenses remain recorded in each skill's frontmatter and source references.
