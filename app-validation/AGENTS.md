# Frontend validation factory

Purpose: turn a portfolio of unvalidated app ideas into separately branded landing pages, interactive mock-data demos and development handoffs. This is an ICM pipeline plus a record library, not the production website.

Start with [CONTEXT.md](CONTEXT.md). Route to:
- Connect current source-of-truth documents: [_shared/CONTEXT.md](_shared/CONTEXT.md).
- Create a new product record: [_templates/concept/CONTEXT.md](_templates/concept/CONTEXT.md); run `python _tools/new_concept.py <slug>` from this folder in a PRIVATE workspace.
- Resume existing product: its `concepts/<slug>/CONTEXT.md`; read only the first stage with no passing check.
- Review batch status: `python _tools/status.py`.
- Change artwork/design: read only the concept's 02_design contract and its references.
- Implement frontend: read 03_frontend and its accepted design.
- Prepare later backend/payment/business work: read 04_handoff.
- QA: read 05_verify.

This public folder contains blank reusable contracts only. Copy it into a private validation workspace before instantiating actual ideas. Never put sensitive research, credentials or launch approvals in this library. Do not publish, buy domains, activate payments or deploy without owner approval. Preserve the existing business website. A mock demo is not a paid launch.

Method: [ICM Architect](https://github.com/RinDig/icm-architect), MIT, Van Clief & McDermott. No original design library files are moved.
