# Progress: Release 1

Status of each lesson in docs/lessons.md. Updated when a lesson ends.

**Current lesson:** 5

## Phase 0: Foundations

| # | Lesson | Status | Notes |
|---|--------|--------|-------|
| 1 | Repository skeleton | Done | Nov 26 to 27, 2026. Local PostgreSQL is 17; host port set by `POSTGRES_HOST_PORT` |
| 2 | CI with GitHub Actions | Done | Nov 27 to 30, 2026. Ruleset on `main` requires `orchestrator` and `gateway` checks; proof in pull request 4 (closed) |
| 3 | Terraform: dev project, Cloud Run | Done | Nov 30 to Dec 1, 2026. Dev environment destroyed and rebuilt with `infra/deploy.sh`: both health checks 200, gateway 403 without a token. Bootstrap root is not rebuilt from empty (ADR-13). Terraform is not yet checked in CI |
| 4 | Database v1 and row-level security | Done | Dec 1 to 2, 2026. 9 tests in CI against PostgreSQL 17; the four isolation tests fail when row-level security is switched off. Only `app.organizations` exists. Open for lesson 20: how an operator creates an organization, and whether to add `force row level security` (ADR-14) |
| 5 | Tracing across Python and Rust | Not started | |

## Spikes

| # | Question | Status | Notes |
|---|----------|--------|-------|
| S1 | Gmail Internal app refresh token lifetime | Not started | |
| S2 | QuickBooks sandbox parity | Not started | |

## Phase 1: Gateway core in Rust

| # | Lesson | Status | Notes |
|---|--------|--------|-------|
| 6 | Rust through Axum | Not started | |
| 7 | SQLx | Not started | |
| 8 | Caller identity | Not started | |
| 9 | Audit log | Not started | |
| 10 | Idempotency | Not started | |
| 11 | Credential vault | Not started | |
| 12 | Tool pipeline | Not started | |

## Phase 2: Integrations and approvals

| # | Lesson | Status | Notes |
|---|--------|--------|-------|
| 13 | OAuth connect flow | Not started | |
| 14 | `MailboxConnector` trait and Gmail connector | Not started | |
| 15 | Attachments to Cloud Storage, labels | Not started | |
| 16 | QuickBooks: OAuth, vendor cache, bill query | Not started | |
| 17 | Drive upload | Not started | |
| 18 | Approvals | Not started | |
| 19 | Approved writes | Not started | |

## Phase 3: Orchestrator and AI

| # | Lesson | Status | Notes |
|---|--------|--------|-------|
| 20 | Orchestrator API | Not started | |
| 21 | Model interface | Not started | |
| 22 | Evaluation harness | Not started | |
| 23 | Email classification | Not started | |
| 24 | Bill extraction | Not started | |
| 25 | Validation in code | Not started | |
| 26 | LangGraph workflow | Not started | |
| 27 | Scheduling | Not started | |
| 28 | Hostile input suite | Not started | |

## Phase 4: Dashboard and briefing

| # | Lesson | Status | Notes |
|---|--------|--------|-------|
| 29 | Next.js app with sign-in | Not started | |
| 30 | Approvals screen | Not started | |
| 31 | Overview, Activity and Settings | Not started | |
| 32 | Daily briefing | Not started | |

## Phase 5: Production readiness

| # | Lesson | Status | Notes |
|---|--------|--------|-------|
| 33 | Service levels, dashboards and alerts | Not started | |
| 34 | Cost tracking and operator pause | Not started | |
| 35 | Prod environment, deploy and rollback | Not started | |

## Running alongside

| Item | Status | Notes |
|------|--------|-------|
| Evaluation set: 100 bills, 300 emails | Not started | |
| 5 interviews with owners or bookkeepers | Not started | |
| Dev Google Workspace | Not started | |
| QuickBooks Online sandbox company | Not started | |