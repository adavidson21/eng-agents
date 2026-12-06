# Workspace repo map

Agents: use this file to choose repos for a work item. First match the work item to a product (Products and Glossary), then use that product's repo table, then apply the change order.

This is the eval workspace for Tandem (eng-agents). Everything in it is made up.

## Repos

| Folder | What it is (one line) | Stack | Shared? |
|---|---|---|---|
| sample-api | Order pricing library: order totals, discounts | .NET 8, xUnit | No |
| portal-ui | Customer portal: orders list, order page, refunds | Angular 18, Playwright | No |

## Products

### Orders

Also called: Ordering, order pricing

| Repo | What lives here for this product | Typical changes |
|---|---|---|
| sample-api | Order model and total calculation | Pricing rules, discounts |

- Change order: sample-api

### Portal

Also called: customer portal

| Repo | What lives here for this product | Typical changes |
|---|---|---|
| portal-ui | Pages customers use to see and refund orders | Pages, forms |

- Change order: portal-ui
- Entry points: `portal-ui/src/app/app.routes.ts`
