# 05_verify — demonstrate readiness without pretending to launch

## Inputs
- Working: outputs and passing checks from 01_intake, 02_design, 03_frontend, 04_handoff; actual local preview and screenshots.
- Reference: [design QA router](../../../_shared/CONTEXT.md), Web QA by Assertion, release checklist.

## Process
1. Cold-walk the landing→demo journeys on mobile/desktop; compare all named screens to design manifest and verify honest mock-data labels, CTA destination, accessibility and failure states. Test builds and capture real visual evidence.
2. Check every referenced artifact and plan; distinguish tested, assumed, deferred and blocked. Verify no credentials, customer data, private plans or unauthorized release actions leaked into public artifacts.
3. Write review receipt with real local route, build/test commands & results, open issues, next steps and handoff links. State that actual demand, revenue and production readiness are not demonstrated. If approved publishing is requested later, follow release gates separately.

## Outputs
- `output/REVIEW.md`: readiness receipt, preview link/path, acceptance matrix, supporting evidence.
- `output/check.md`

## Check
Pass only when actual frontend journeys are visually and functionally checked, every requested output exists, every backend/payment/video claim is accurate, and all remaining blockers are stated.
