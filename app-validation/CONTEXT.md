# Workspace map

Repeat one record per app idea. The factory stays stable; each record owns its outputs. Use stages in this order:

1. [01_intake](_templates/concept/01_intake/CONTEXT.md): current prompt, demand, scope.
2. [02_design](_templates/concept/02_design/CONTEXT.md): brand, screen map, assets and UI kit.
3. [03_frontend](_templates/concept/03_frontend/CONTEXT.md): responsive landing and clickable synthetic demo.
4. [04_handoff](_templates/concept/04_handoff/CONTEXT.md): complete technical and commercial plans, no backend implementation.
5. [05_verify](_templates/concept/05_verify/CONTEXT.md): real browser tests, review packet; distinguish demo from launch.

Each stage writes its own `output/check.md` only after performing its named check: first line `pass` or `fail: reason`. Fail or missing inputs stops that record; other records may continue. Never claim a pass based on a manifest alone. Status is derived by the status tool, not manually duplicated.

Keep all public landing routes in one separate private validation-site repo, with a distinct per-concept brand and code folder. Preserve existing deployed or validated products separately. For later graduation, extract the concept into a dedicated product repo with its own environment and domain, subject to founder decision.

The current commercial library and existing GitHub design references outrank generic template suggestions; the owner's latest frontend-only instruction scopes actual implementation. Full master prompt remains intact; record deferred backend, payments and production-video tasks rather than saying they were built.
