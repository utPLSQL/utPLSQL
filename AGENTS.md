# Agent instructions

`CONTRIBUTING.md` holds everything a contributor needs: the project overview,
coding standards, engineering principles, refactoring rules, the CBAC and SQL
macro rules, the local environment, the self-testing model, how to run tests
and apply changes, how to register new objects, and the architecture. Read it
before making changes. This file adds only what applies to AI agents.

## Before making changes

- Inspect the relevant package specification, package body, and tests before
  editing.
- Keep changes focused on the requested behavior.
- Check whether the change touches CBAC, SQL macros, install order, or supported
  Oracle versions, and follow the matching sections of `CONTRIBUTING.md`.
- Don't search, read or edit `utPLSQL_latest_release/`, `utPLSQL-cli/` or
  `coverage.html_assets/`. They are downloaded or generated copies.

## PL/SQL changes

- Treat package specifications and documented behavior as public interfaces.
  Preserve compatibility with the Oracle versions and public APIs the project
  supports.
- Match the naming, formatting, and error-handling patterns in nearby code.
- Add or update tests for behavior changes, following existing test patterns.
- Do not introduce a new data representation or change public interfaces unless
  the task calls for it.

## Security and quality

- For security-sensitive changes, consider input validation, dynamic SQL,
  schema and object name handling, and privilege boundaries. Follow the
  existing security patterns in the relevant code.
- If you identify a possible security vulnerability, follow `SECURITY.md`. Do
  not disclose it in a public issue or pull request.
- CI runs a SonarCloud scan. Report its result when available. Do not introduce
  new Sonar requirements or claim a scan passed unless it was run.

## Local environment and safety

- `development/env.sh` is the developer's local configuration. Do not change
  it unless asked, commit it, or expose its credentials in output.
- Do not remove or recreate the local database container without explicit
  authorization, because doing so deletes its contents.
- Run the scripts that drop users or objects (`development/install.sh`,
  `cleanup.sh`, `refresh_ut3.sh`, the performance suite's `setup` and `drop`)
  only after checking that `CONNECTION_STR` points at a disposable database.
- You can't answer prompts: run SQL clients as shown in "Running SQL from a
  script" in `CONTRIBUTING.md` (`-S -L`, heredoc ending in `exit`).
- Start the full test run (`test/run_tests.sh`) in the background; it runs for
  a long time.

## Verification

- Use commands documented in `CONTRIBUTING.md`; do not guess at project
  commands.
- Run the narrowest relevant checks first.
- Report which relevant checks you ran and their results. If a check could not
  be run, say which one and why.
- Do not claim a check passed unless it was actually run.
- For performance work, report the measurements and the conditions used.
