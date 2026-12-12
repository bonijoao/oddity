# An agent skill for oddity

`oddity-expert` teaches a coding agent to carry an outlier analysis with the R
package [oddity](https://github.com/bonijoao/oddity) from the raw table to a
report: which columns to score, what the score cannot see, how to set the
cut-off, where the steps go in a recipe, and when to stop and ask. It is plain
Markdown in the [Agent Skills](https://agentskills.io/specification) format, and
it is not part of the R package: `R CMD build` leaves this folder out.

```text
oddity-expert/
  SKILL.md                      when oddity fits, the workflow, pitfalls, report
  references/workflow.md        every step, worked on one data set
  references/choosing.md        outliers in combination, ECOD or COPOD, contamination
  references/interpretation.md  scores, contributions, new data, known labels
  references/recipes.md         the two recipes steps, order, leakage, evaluation
  references/api.md             signatures, condition classes, usual errors
regen.R                         rewrites the blocks derived from the package
check.R                         the gate, run by .github/workflows/skills.yaml
```

## Install

The agent also needs R with oddity installed.

**Claude Code**, for all your projects (in a Unix shell or Git Bash; needs git):

```sh
d=$(mktemp -d) && git clone -q --depth 1 --filter=blob:none --sparse https://github.com/bonijoao/oddity "$d" && git -C "$d" sparse-checkout set skills/oddity-expert && mkdir -p ~/.claude/skills && cp -r "$d/skills/oddity-expert" ~/.claude/skills/
```

For one project, run it in the project folder with `.claude/skills` in place of
`~/.claude/skills`. Run it again to update.

**Codex and other agents**: copy the folder `oddity-expert` to the place where
the agent looks for skills, with the same command and another destination. If
the agent has no such place, copy it to a `skills/` folder of the project and
add a line to the instructions file of the project (such as `AGENTS.md`):

```text
For outlier detection in R, read skills/oddity-expert/SKILL.md first and follow it.
```

## What makes it real

The criteria are those PyOD sets for its `od-expert` skill, made stricter. Each
one is enforced by `check.R` or stated with its evidence in the text.

1. **A complete workflow**, from profiling the data to the report. The agent
   goes on by itself and asks only in the cases listed under "Stop and ask".
2. **Knowledge the agent would not have**: what the method is blind to, with
   the way around it. The pitfalls come from watching agents do realistic tasks
   without the skill.
3. **Everything named exists.** Functions, arguments, choices, condition classes
   and elements of a fit are checked against the package, and functions of other
   packages against those packages.
4. **Everything shown runs.** Each `r` block is executed, and blocks that show an
   error must fail with the stated class.
5. **Claims are tested where they can be.** What the text says about the
   behaviour of the methods is asserted with `stopifnot()` in the blocks.
6. **Grounded in the sources.** Statements about the methods cite the papers or
   the help pages. Rules of thumb are called so.

## Maintain

The prose is written by hand. `<!-- Source: ... -->` comments say where a section
comes from: when that source changes, read the section again.

Blocks between `<!-- BEGIN KB-DERIVED: name -->` and
`<!-- END KB-DERIVED: name -->` come from the package (version, signatures,
detectors, conditions). Do not edit them. After changing the package:

```sh
Rscript skills/regen.R
Rscript skills/check.R
```

`check.R` needs pkgload, yaml and the suggested packages of oddity, plus MASS,
dbscan, hardhat, isotree, remotes, rsample, solitude and tune for some blocks and
names. Without one of these, what needs it is skipped with a note; with
`SKILL_CHECK_STRICT=true`, as in CI, it fails.

Rules for the blocks:

- Every fence says what it is: `r` (executed), `sh`, `markdown` or `text`.
- The blocks of a file run in order, in a new R process for each file.
- `# error expected: <class>`, `# warning expected: <class>` and
  `# requires: <package>` as first lines change what is expected of a block.
- A new export of oddity stops `regen.R` until it is added to
  `oddity_functions()`, so that it does not go undocumented here.

Before changing the guidance, give an agent without the skill a realistic task
and see what goes wrong; write for that, and run the task again with the skill.
