---
type: project
created: 2026-05-25
updated: 2026-05-25
---

# Project Conventions

## Git Workflow
- Always create a new dedicated branch for major code changes.
- Branch name format should follow: `feature/[task-slug]` or `fix/[bug-slug]`.

## Frontend & Styling
- **Fullscreen responsive:** Do not place fixed-width restrictions on `#root` wrapper (use `width: 100%`, `min-height: 100vh` to fit widescreen 16:9).
- **Typography standard:** Pair `'IBM Plex Sans Thai'` (Thai) with `'Inter'` (English/numbers) for premium enterprise utility UI.
- **Animations:** Wrap main view Outlet with entry animations (`page-container-transition`) and use spring hover/active scale transformations for cards and buttons.
- **Autofill forms correction:** Include `-webkit-autofill` overrides in `index.css` to keep input backgrounds consistent on browser autocomplete events.
