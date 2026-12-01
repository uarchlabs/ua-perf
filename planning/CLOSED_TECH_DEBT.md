<!-- SPDX-License-Identifier: Apache-2.0                        -->
<!-- Copyright (c) 2026 Jeff Nye, uarchlabs.com                 -->
<!-- SPDX-FileCopyrightText: 2026 Jeff Nye <jeff@uarchlabs.com> -->
# ua-perf closed technical debt
```
 FILE:    CLOSED_TECH_DEBT.md
 SOURCE:  various
 STATUS:  STABLE
 UPDATED: 2026-11-30
 CONTACT: Jeff Nye
```

This hold technical debt items that have been closed. These are moved
from PROJECT_STATUS.md to this file to reduce context found in 
PROJECT_STATUS.md.

## Technical Debt

General technical debt, performance and verification have their own table

| #     | Item                | Resolution                                     |
|-------|---------------------|------------------------------------------------|
| TD-01 | uatf correct-path   | Closed 2026-11-30 without a fix: uatf was      |
|       | and wrong-path      | abandoned and the trace format is STF. The     |
|       | inclusion. uatf v1  | reserved wrong-path record kind no longer      |
|       | was correct path    | exists. UPT stays correct path only            |
|       | only, with a        | (2026-11-19); wrong-path effects are studied   |
|       | reserved wrong-path | in UPE.                                        |
|       | record kind.        |                                                |

---

## Performance / Verification Debt

Technical debt specific to performance and verification

| #  | Unit                | Item and status                                   |
|----|---------------------|---------------------------------------------------|
| -  | nothing             |                                                   |

---

# HAND-FIX Records

These records describe the results of hand modifications.

Nothing at the moment.

| #  | Unit                | Problem/fix/status                                |
|----|---------------------|---------------------------------------------------|
| -  | nothing             |                                                   |

# BUG Records

Problems found in the design or methodology outside the normal 
development/test flows.  These are recorded as reference for directed tests

| #  | Unit                | Problem/fix/status                                |
|----|---------------------|---------------------------------------------------|
| -  | nothing             |                                                   |

---

