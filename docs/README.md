# Documentation Index

This directory contains cross-platform engineering documentation, system-design material and diagrams. Engine-specific implementation details belong in the relevant `platforms/<engine>/` directory; reusable operating procedures belong in `operations/`.

## Start with the publication

- [Database Reliability Engineering Knowledge Hub](https://databaseinternalmechanism.com/)
- [Articles and engineering guides](https://databaseinternalmechanism.com/articles/)
- [Verified article-to-code map](ARTICLE-MAP.md)
- [Repository landing page](../README.md)
- [Brand and visual identity](../BRAND.md)

## Engineering documentation

| Topic | Location |
|---|---|
| Database system design | [Database System Design](database-system-design/README.md) |
| Architecture diagrams | [Diagrams](diagrams/) |
| Editable Excalidraw sources | [Excalidraw](excalidraw/) |
| Platform-specific operational guides | [Platform index](../platforms/README.md) |
| Cross-platform runbooks | [Operations](../operations/) |
| Architecture references and case studies | [Reference library](../reference/) |

## Documentation ownership

- Keep reusable implementation guidance close to the code or platform it describes.
- Keep cross-platform design material here.
- Keep operational procedures in `operations/`.
- Update this index when a new top-level documentation collection is added.
- Link to blog articles only after publication and URL verification.
- State the tested scope and limitations; do not imply unverified production readiness.

## How the blog and repository fit together

The Knowledge Hub explains the why: architecture, principles, trade-offs, design choices and operational reasoning. The repository provides the how: scripts, diagnostics, automation, runbooks, diagrams and validation assets. Maintain bidirectional links where the relationship is direct and useful.
