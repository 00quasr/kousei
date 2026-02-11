# CLAUDE.md

## Project
[PROJECT_NAME] - [One sentence description]

Stack: Next.js 15, TypeScript, Tailwind CSS, Supabase

## Commands

```bash
npm run dev          # dev server
npm run build        # production build
npm run lint         # eslint
npm run typecheck    # tsc --noEmit
npm test             # vitest
npm run test:e2e     # playwright
```

## Structure

```
src/
├── app/              # Next.js app router
├── components/
│   ├── ui/           # Generic UI primitives
│   └── features/     # Feature-specific
├── lib/              # Utilities, helpers
├── hooks/            # Custom React hooks
├── types/            # TypeScript types
└── services/         # API clients
```

## Code Style

- TypeScript strict mode, no `any`
- Functional components, hooks only
- Named exports for components
- `camelCase` for functions/variables
- `PascalCase` for components/types
- Server components by default, `"use client"` only when needed
- Zod for validation
- Colocation: keep related files together

## Design Principles

- Minimalistic, calm, clean
- Few colors: neutral base + one primary accent
- Intentional whitespace
- No visual clutter
- Typography hierarchy over boxes
- Alignment over decoration
- Responsive by default
- If in doubt: remove, then reassess

## Git

- `feature/[name]` or `fix/[name]`
- Commits: `type(scope): message`
- Run lint + typecheck before commit

## UI Development

Use agent-browser for screenshot-driven validation:
- Take screenshots before/after changes
- Validate spacing, alignment, typography
- Check 2+ breakpoints
- Test empty/loading/error states

## Gotchas

-
-

## Environment

```
NEXT_PUBLIC_SUPABASE_URL=
NEXT_PUBLIC_SUPABASE_ANON_KEY=
DATABASE_URL=
```

## Links

- Repo:
- Docs:
- Staging:
- Prod:
