# Contributing to Database Reliability Engineering

Thank you for contributing. This repository is the implementation companion to the [DBRE Knowledge Hub](https://databaseinternalmechanism.com/). Contributions should be technically accurate, reproducible, operationally safe and easy to navigate.

## Before opening a change

1. Read the [repository README](README.md), [brand reference](BRAND.md) and the relevant platform README.
2. Search for an existing implementation before adding a duplicate.
3. Keep changes focused; avoid unrelated renames or directory restructuring.
4. Use a descriptive branch and commit message.
5. Never commit credentials, tokens, connection strings, private keys, customer data or production identifiers.

## Where new content belongs

| Content | Preferred location |
|---|---|
| Engine-specific diagnostics and operating guidance | `platforms/<engine>/` |
| Reusable runbooks and operating standards | `operations/` |
| Terraform, Ansible and shared infrastructure | `infrastructure/` |
| Scripts and deployment helpers | `automation/` |
| Dashboards, alerts and monitoring rules | `observability/` |
| Migration runbooks and migration assets | `migrations/` |
| Cross-platform architecture, case studies and reference material | `reference/` |
| Standalone tools and engineering projects | `projects/<project>/` |
| Historical or superseded material | `archive/` |

Do not move existing files solely to make the structure look different. Preserve working paths unless a move has a clear maintenance benefit and all references are updated.

## Technical documentation requirements

For a script, diagnostic query, runbook or infrastructure example, document the applicable items:

- Purpose and intended operator.
- Supported database engine, version, cloud service and operating system.
- Prerequisites, dependencies and required permissions.
- Whether the asset is read-only, observational or changes state.
- How to execute it and where outputs are written.
- Expected output and how to interpret it.
- Known limitations, failure modes and performance considerations.
- Validation performed, including what has not been tested.
- Production risks, change-control requirements and rollback steps for mutating operations.
- Relevant vendor documentation.

Do not label an asset production-ready unless it has been validated in a representative environment. A skipped, unavailable or unevaluated check is not a healthy result.

## Safety and security

- Default diagnostics to read-only access and least privilege.
- Do not include destructive commands without explicit warnings, preconditions and recovery guidance.
- Never force failover, quorum, data movement or service restarts as an unqualified troubleshooting step.
- Use placeholders for hostnames, accounts, secrets and identifiers.
- Keep sample configuration files free of real credentials.
- Do not upload customer logs, query text, database exports or identifiable infrastructure details.

## Validation checklist

Before submitting a pull request:

- [ ] Validate syntax with the appropriate parser, linter or compiler.
- [ ] Run relevant unit tests and safe offline/synthetic tests.
- [ ] Review permissions and confirm read-only behavior where claimed.
- [ ] Check paths, commands and links from the repository root.
- [ ] Confirm examples use placeholders and contain no secrets.
- [ ] Document engine/version scope and known limitations.
- [ ] Update the relevant README or documentation index.
- [ ] Add or update the blog cross-reference only when the related article is published and its URL is verified.

Do not claim live database, cloud or cluster validation if only static checks or synthetic fixtures were run.

## Pull request expectations

A useful pull request explains:

1. The operational or engineering problem being addressed.
2. The design and implementation approach.
3. Scope, prerequisites and compatibility.
4. Safety model and possible production impact.
5. Tests and validation evidence.
6. Known gaps and follow-up work.

Keep changes reviewable. Include before/after examples or sanitized output where that helps reviewers assess behavior.

## Blog and repository relationship

Substantial guides may live on the [DBRE Knowledge Hub](https://databaseinternalmechanism.com/), while executable or reusable assets live here. Maintain bidirectional links where the article and implementation directly correspond. The [article-to-code map](docs/ARTICLE-MAP.md) is the index for verified relationships.

## Questions and issues

Use GitHub Issues for defects, documentation gaps and proposed improvements. Include sanitized reproduction steps, relevant versions and expected versus actual behavior.
