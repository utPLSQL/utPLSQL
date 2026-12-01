# Agent instructions

## Project context

This repository contains utPLSQL, a unit-testing framework for Oracle PL/SQL.
Preserve compatibility with the Oracle versions and public APIs supported by
the project.

## Before making changes

- Read `CONTRIBUTING.md` and follow its coding standards, engineering
  principles, refactoring guidance, and testing requirements.
- Inspect the relevant package specification, package body, and tests before
  editing.
- Keep changes focused on the requested behavior.
- Check whether the change touches CBAC, SQL macros, install order, or supported
  Oracle versions. Follow the relevant guidance in `CONTRIBUTING.md`.

## PL/SQL changes

- Treat package specifications and documented behavior as public interfaces.
- Match the naming, formatting, and error-handling patterns in nearby code.
- Add or update tests for behavior changes, following existing test patterns.
- Do not introduce a new data representation or change public interfaces unless
  the task calls for it.

## Performance work

- Compare results using the same Oracle version, environment, and workload.
- Report the measurements and conditions used. Do not present an unmeasured
  performance improvement as established.

## Security and quality

- For security-sensitive changes, consider input validation, dynamic SQL,
  schema and object name handling, and privilege boundaries. Follow the
  existing security patterns in the relevant code.
- If you identify a possible security vulnerability, follow the repository's
  private security-reporting process, if one is documented. Do not disclose it
  in a public issue or pull request.
- If the project's CI runs SonarQube or SonarCloud, report its result when
  available. Do not introduce new Sonar requirements or claim a scan passed
  unless it was run.

## Local environment and safety

- Treat `development/env.sh` as local configuration. Do not commit it or expose
  its credentials in output.
- Treat the directory configured by `UTPLSQL_DIR` as a read-only upstream
  reference for self-testing. Do not make feature changes there; make them
  under `source/` and `test/`. `development/refresh_sources.sh` deletes and
  recreates the configured directory.
- Before running database tests, check that the local environment is configured
  as described in `CONTRIBUTING.md`.
- Do not remove or recreate the local database container without explicit
  authorization, because doing so deletes its contents.
- Do not edit generated version strings in `source/`, `VERSION`, or `BUILD_NO`.

## Verification

- Use commands documented in `CONTRIBUTING.md`; do not guess at project
  commands.
- Run the narrowest relevant checks first.
- Report which relevant checks you ran and their results. If a check could not
  be run, say which one and why.
- Do not claim a check passed unless it was actually run.
