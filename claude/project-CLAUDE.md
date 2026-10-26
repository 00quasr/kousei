# Rules for agents in this repo

## Commands
- Install: `pnpm install`
- Tests: `pnpm test -- --maxWorkers=2`   (never more than 2 workers, other agents run in parallel)
- Lint: `pnpm lint`
- Dev server: `pnpm dev -- --host` – only when needed, stop it when you are done

## Way of working
- You work in your own git worktree on your own branch. Never commit to main.
- Done means: tests green, lint clean, commit, push, `gh pr create` with a short description.
- Ask before adding new dependencies.
- Containers: use `docker` (rootless). Use ports above 1024.

## Secrets
- Use `.env.test` for tests (test values only).
- Never read or decrypt `.env`, `secrets.enc.env` or any keys.
