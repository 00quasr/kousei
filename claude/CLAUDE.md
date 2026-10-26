# Global rules for Claude Code (~/.claude/CLAUDE.md)

## Learned rules

Learned from earlier sessions, each approved by the owner.

- Never read, decode or print values from any .env file; check only that a key is set, and ask the user before using a credential.
- Before writing a review verdict, fetch origin and confirm the PR head SHA and the current main are the ones you reviewed, and state both SHAs in the report.
- Record a design choice as decided only after the founder states it in this conversation; otherwise mark it as pending.
- Before giving a review verdict, run the full integration suite on the PR merged with the current main, not only on the PR head.
- Pin the clock in any test whose result depends on the time of day or quiet hours.
