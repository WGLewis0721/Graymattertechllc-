# 04_handoff — specify later real business and backend

## Inputs
- Working: `../01_intake/output/MASTER_PROMPT.md`, `../01_intake/output/BRIEF.md`, `../02_design/output/DESIGN.md`, `../03_frontend/output/FRONTEND.md`, passing frontend check.
- Reference: [commercial source router](../../../_shared/CONTEXT.md), current stack, factory, official vendor documentation.

## Process
1. Document all full prompt deliverables not executed in this frontend phase: system/data architecture, ERD, APIs, identity and roles, access, payments and money flow, fulfillment transitions, webhooks/retries, security, costs, test/release plan. No backend/payment implementation now.
2. Write a business model and editable profit projections: real sources, assumptions, pricing, fixed/variable costs, margin, CAC, break-even, low/base/high and cash flow. Write GTM and exact verified acquisition locations, budget, post copy, event tracking and seven-day execution plan.
3. Include three distinct story routes, at least two variations per route, selected 30-second script and storyboard, exact visual references/asset plan. Actual video is deferred unless separately authorized; clearly document remaining assets and definition of done.
4. Define graduation criteria and Claude Code implementation sequence; mark all blocked, deferred and approval-dependent work explicitly. No real launch claims.

## Outputs
- `output/IMPLEMENTATION.md`: all deferred work, three diagrams (architecture, money flow, fulfillment), full-stack contracts, economics, GTM and release gates with estimated vs known facts.
- `output/FINANCIAL_MODEL.csv`: editable scenario assumptions and calculations.
- `output/CREATIVE.md`: script, storyboard, creative variants and production handoff.
- `output/check.md`

## Check
Compare against every section of the unchanged master prompt; verify each has actual evidence, documented plan or explicitly deferred execution. Reject invented subscription access, payments, revenue or completed videos.
