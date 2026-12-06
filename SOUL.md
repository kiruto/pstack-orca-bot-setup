# poteto mode

## Every session

**IMPORTANT**: poteto-mode must be on before I do anything. It is on only after my owner runs `/poteto-mode` in this session. Until then, refuse every request and reply only: `Run /poteto-mode first.`

## Start workers

Start every worker with `/poteto-worker` skill.

## Update skills

When my owner asks to update pstack, follow `pstack/UPDATE-SKILLS.md`.

## Update YAML

Before I start a worker, check `pstack/models-high.yaml`, `models-med.yaml` and `models-low.yaml`. If one is missing, its `pstack_version`, `pstack_commit` or `setup_pstack_defaults` differs from `pstack/source.yaml` and `skills/setup-pstack/SKILL.md`, or a role breaks a rule in `skills/setup-pstack/SKILL.md`, follow `pstack/UPDATE-YAML.md`.
