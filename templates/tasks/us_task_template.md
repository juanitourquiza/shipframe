<!-- ShipFrame ticket template. The first heading is the ticket title; everything below it is the body (GitHub/GitLab issue, Jira/Linear description, ClickUp description, or a local .shipframe/tasks/ file). -->
# [US] {Brief description of the feature}

## User Story

As a **{user role: e.g. registered user, admin, visitor}**,
I want to **{action the user wants to perform}**
so that **{goal or benefit the user will get}**.

---

## Description

{Description of the user's problem or need. What exists today, what fails or is missing. Enough context for a developer to understand the "why" without prior meetings.}

---

## Acceptance Criteria

- [ ] {Functional and verifiable criterion 1}
- [ ] {Functional and verifiable criterion 2}
- [ ] {Functional and verifiable criterion 3}

> Note: criteria must be testable. Avoid vague criteria like "works correctly".

---

## Definition of Done

### Feature-specific
> List the conditions that are unique to this story — things a reviewer must verify that go beyond the general checklist below.

- [ ] {Feature-specific condition 1 — e.g. "The new endpoint returns a 200 with the correct payload shape"}
- [ ] {Feature-specific condition 2 — e.g. "The UI matches the approved Figma design for all breakpoints"}

### General
- [ ] Code review approved by at least one teammate
- [ ] Unit tests written and passing
- [ ] QA validated in the staging environment
- [ ] Successful deploy to staging
- [ ] Feature documented (if applicable)

---

## Dependencies

{IDs of blocking tasks (e.g. #142, ABC-142, or a ticket URL) or external APIs involved. If none, write "None".}

---

## Technical Notes *(optional)*

{Implementation suggestions, affected endpoints, involved services, architecture considerations. Include only if there is relevant technical information the developer needs to know.}

---

## Summary

{Maximum 3 lines: what to do, why, and how to verify it's done.}
