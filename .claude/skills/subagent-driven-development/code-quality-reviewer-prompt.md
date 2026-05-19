# Code Quality Reviewer Prompt Template

Purpose: Verify implementation is well-built (clean, tested, maintainable)

Only dispatch after spec compliance review passes.

Use the code-reviewer template from requesting-code-review skill.

Additional checks:
- Does each file have one clear responsibility?
- Are units decomposed so they can be understood and tested independently?
- Is the implementation following the file structure from the plan?

Returns: Strengths, Issues (Critical/Important/Minor), Assessment
