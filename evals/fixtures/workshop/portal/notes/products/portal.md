---
title: Portal
also-called: [customer portal]
repos: [portal-ui]
tags: [product, product/portal]
---
# Portal

## Summary

Where customers see and refund their orders.

## Business rules

- A refund needs a reason.

## Acceptance flows

- FLOW-1: Orders list. Given a customer with orders, when they open Orders, then each order shows its number, total and status. Pages: /orders
- FLOW-2: Open an order. Given a paid order, when the customer opens it from the list, then the order page shows its lines and total. Pages: /orders/:id
- FLOW-3: Refund with a reason. Given a paid order, when the customer refunds it with a reason, then the order shows Refunded and the reason. Pages: /orders/:id/refund

## Gotchas

## Remembered
