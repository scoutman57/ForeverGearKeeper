# Codex milestone index
Assign one milestone at a time. Read AGENTS.md and the relevant prompt. The addon runtime is in `source/`, and the version comes from `source/ForeverGearKeeper.toc`. Dependencies must be reviewed before execution; owner live checks are not implied by a code commit. P0 remains v0.3.1.
| Milestone | Target | Tasks | Prompt | Report | Dependency |
|---|---|---|---|---|---|
| P0-0 | v0.3.1 | Project Organization | [Prompt](development/prompts/P0-0-project-organization.md) | `development/reports/P0-0-completion-report.md` | None |
| P0-1 | v0.3.1 | FGK-001–003 | [Prompt](development/prompts/P0-1-tooltip-advisory.md) | `development/reports/P0-1-completion-report.md` | None |
| P0-2 | v0.3.1 | FGK-004–007 | [Prompt](development/prompts/P0-2-lock-review-ui.md) | `development/reports/P0-2-completion-report.md` | P0-0, P0-1 |
| P0-3 | v0.3.1 | FGK-008 | [Prompt](development/prompts/P0-3-compatibility-regression.md) | `development/reports/P0-3-completion-report.md` | P0-2 |
| P0-4 | v0.3.1 | FGK-049 | [Prompt](development/prompts/P0-4-release-packaging.md) | `development/reports/P0-4-completion-report.md` | P0-0, P0-3 |
| P0-5 | v0.3.1 | FGK-009 | [Prompt](development/prompts/P0-5-package-live-test.md) | `development/reports/P0-5-completion-report.md` | P0-4 |
| P0-6 | v0.3.1 | FGK-051 | Owner request: critical audit and repair | `development/reports/P0-6-completion-report.md` | P0-5 |
| P1-1 | v0.4.0 | FGK-010–011 | [Prompt](development/prompts/P1-1-categories.md) | `development/reports/P1-1-completion-report.md` | P0-5 |
| P1-2 | v0.4.0 | FGK-012–013 | [Prompt](development/prompts/P1-2-equipment-manager.md) | `development/reports/P1-2-completion-report.md` | P1-1 |
| P1-3 | v0.4.0 | FGK-014–016 | [Prompt](development/prompts/P1-3-category-maintenance.md) | `development/reports/P1-3-completion-report.md` | P1-2 |
| P2-1 | v0.5.0 | FGK-017–019 | [Prompt](development/prompts/P2-1-inventory.md) | `development/reports/P2-1-completion-report.md` | P1-3 |
| P2-2 | v0.5.0 | FGK-020–022 | [Prompt](development/prompts/P2-2-protection.md) | `development/reports/P2-2-completion-report.md` | P2-1 |
| P2-3 | v0.5.0 | FGK-023 | [Prompt](development/prompts/P2-3-inventory-integrations.md) | `development/reports/P2-3-completion-report.md` | P2-2 |
| P3-1 | v0.6.0 | FGK-024–025 | [Prompt](development/prompts/P3-1-bis-data.md) | `development/reports/P3-1-completion-report.md` | P2-3 |
| P3-2 | v0.6.0 | FGK-026–027 | [Prompt](development/prompts/P3-2-gear-scoring.md) | `development/reports/P3-2-completion-report.md` | P3-1 |
| P3-3 | v0.6.0 | FGK-028–029 | [Prompt](development/prompts/P3-3-quest-and-retention.md) | `development/reports/P3-3-completion-report.md` | P3-2 |
| P3-4 | v0.6.0 | FGK-030 | [Prompt](development/prompts/P3-4-additional-classes.md) | `development/reports/P3-4-completion-report.md` | P3-3 |
| P4-1 | v0.7.0 | FGK-031–033 | [Prompt](development/prompts/P4-1-shopping-and-ah.md) | `development/reports/P4-1-completion-report.md` | P3-4 |
| P4-2 | v0.7.0 | FGK-034–035 | [Prompt](development/prompts/P4-2-acquisition-data.md) | `development/reports/P4-2-completion-report.md` | P4-1 |
| P5-1 | v0.8.0 | FGK-036–038 | [Prompt](development/prompts/P5-1-dashboard-filters.md) | `development/reports/P5-1-completion-report.md` | P4-2 |
| P5-2 | v0.8.0 | FGK-039–041 | [Prompt](development/prompts/P5-2-review-tooltips-export.md) | `development/reports/P5-2-completion-report.md` | P5-1 |
| P6-1 | v0.9.0 | FGK-042–043 | [Prompt](development/prompts/P6-1-performance-migrations.md) | `development/reports/P6-1-completion-report.md` | P5-2 |
| P6-2 | v0.9.0 | FGK-044–046 | [Prompt](development/prompts/P6-2-tests-documentation.md) | `development/reports/P6-2-completion-report.md` | P6-1 |
| P7-1 | v1.0.0 | FGK-047–048 | [Prompt](development/prompts/P7-1-beta-release-blockers.md) | `development/reports/P7-1-completion-report.md` | P6-2 |
| P7-2 | v1.0.0 | FGK-050 | [Prompt](development/prompts/P7-2-distribution.md) | `development/reports/P7-2-completion-report.md` | P7-1 |

## Standard invocation
Read AGENTS.md, PROJECT_PLAN.md, AGENT_PROMPTS.md and the assigned prompt. Execute that milestone only, save its completion report, update verified checklist items, commit and push if authorized, then stop.
