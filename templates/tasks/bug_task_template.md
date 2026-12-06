<!-- ShipFrame ticket template. The first heading is the ticket title; everything below it is the body (GitHub/GitLab issue, Jira/Linear description, ClickUp description, or a local .shipframe/tasks/ file). -->
# [BUG] {Short description of the incorrect behavior}

## Severity

**{Critical / High / Medium / Low}** — {Brief justification: e.g. "blocks the payment flow in production" / "affects mobile layout but has a workaround"}

---

## Current Behavior

{What happens today. Be specific and objective. Include evidence when possible:}

- Screenshot: {attach or describe}
- Log / exact error: `{paste the error or write N/A}`
- Affected URL or route: `{e.g. /dashboard/settings}`

---

## Expected Behavior

{What should happen according to the design or business logic. Describe the correct state of the system.}

---

## Steps to Reproduce

1. Go to {URL or section}
2. {Specific action: e.g. "Click the 'Save' button"}
3. {Observe: what happens that shouldn't}

**Frequency:** {Always / Sometimes / Rarely / Could not reproduce locally}

---

## Environment

- **Browser / OS / Device:** {e.g. Chrome 124 / macOS 14 / iPhone 15}
- **Affected environment:** {Production / Staging / Local}
- **Build version:** {e.g. v2.3.1 or commit hash if applicable}

---

## User Impact *(optional)*

- **Affected users:** {Approximate number or percentage, if known}
- **Workaround available:** {Yes — describe it / No}

---

## Summary

{Maximum 3 lines: what is broken, where it occurs, and how to confirm the fix worked.}
