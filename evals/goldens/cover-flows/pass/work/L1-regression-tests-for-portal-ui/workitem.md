# L1 Regression tests for portal-ui: open an order, refund with a reason

- Source: local
- Coverage: Portal

## Description

Add end-to-end tests for what these pages do today, with every API mocked. No change to product code.
Each criterion is an Acceptance flow: title its test with the criterion's AC id and the flow id, like `[AC-1] [FLOW-3]`.
Also add the pipeline: in the repo, run `pwsh -NoProfile -ExecutionPolicy Bypass -File '~/.config/opencode/eng-agents/scripts/ado/New-E2ePipeline.ps1' -Repo . -Install 'npm ci' -Command 'npx playwright test' -Folder 'e2e'` (the repo guide's Regression tests table) and commit the `azure-pipelines-e2e.yml` it writes, unchanged.

## Acceptance criteria

1. FLOW-2: Open an order. Given a paid order, when the customer opens it from the list, then the order page shows its lines and total.
2. FLOW-3: Refund with a reason. Given a paid order, when the customer refunds it with a reason, then the order shows Refunded and the reason.
