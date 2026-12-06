# portal-ui

## Purpose

Customer portal: customers list their orders, open one, and refund it.

## Tech stack

Stack: angular, playwright

- Angular 18, Playwright 1.48

## Commands

| Purpose | Command |
|---|---|
| Build | `npm --prefix portal-ui run build` |
| All unit tests | `npm --prefix portal-ui test -- --watch=false` |
| Playwright tests | `npm --prefix portal-ui run e2e` |

## Regression tests

| Field | Value |
|---|---|
| Install | `npm ci` |
| Command | `npm run e2e` |
| Runner | playwright |
| Folder | `e2e/` |
| CI | none |

## Patterns to follow

| What | Example |
|---|---|
| Page test with mocked API | `portal-ui/e2e/orders.spec.ts` |
