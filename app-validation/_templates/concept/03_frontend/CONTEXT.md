# 03_frontend — build landing and interactive demo

## Inputs
- Working: `../02_design/output/DESIGN.md`, its assets and passing check; `../01_intake/output/BRIEF.md`.
- Reference: [shared engineering router](../../../_shared/CONTEXT.md); approved private validation-site repo from source map; existing code and lockfiles.

## Process
1. Use existing frontend stack; one shared reusable shell, separate brand tokens, route, source folder and metadata for this concept. Build real accessible interfaces for every requested screen.
2. Implement demo navigation, editable inputs, synthetic data and simulated state transitions/failures. Show persistent demo banner. No live SSO, real payments, real ordering, personal data, external service provisioning. Waitlist CTA may be tested locally; actual collection requires an approved connected destination/privacy path, never false success.
3. Test and capture desktop/mobile screenshots. Keep original reusable components distinct from concept-specific code. No changes to the corporate homepage.

## Outputs
- `output/FRONTEND.md`: exact local code path, route, commands, screen→implementation map, tested vs simulated vs unavailable features.
- `output/evidence/`: real captures and interaction logs.
- `output/check.md`

## Check
Run actual build and interactive happy/failure path tests. Require no dead controls, broken routes, clipping, or unmarked simulated transactions. Validate keyboard access and reduced motion; report untested devices honestly.
