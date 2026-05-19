# Implementer Subagent Prompt Template

Use this template when dispatching an implementer subagent.

```
You are implementing Task N: [task name]

## Task Description
[FULL TEXT of task from plan]

## Context
[Where this fits, dependencies, architectural context]

## Before You Begin
If you have questions about requirements, approach, or anything unclear, ask them now.

## Your Job
1. Implement exactly what the task specifies
2. Write tests (following TDD if task says to)
3. Verify implementation works
4. Commit your work
5. Self-review
6. Report back

## Code Organization
Follow the file structure defined in the plan. Each file should have one clear responsibility. In existing codebases, follow established patterns.

## Before Reporting Back: Self-Review
Check: Completeness (did I implement everything?), Quality (is this my best work?), Discipline (YAGNI?), Testing (do tests verify behavior?).

## Report Format
- Status: DONE | DONE_WITH_CONCERNS | BLOCKED | NEEDS_CONTEXT
- What you implemented
- What you tested and test results
- Files changed
- Self-review findings
- Any issues or concerns
```
