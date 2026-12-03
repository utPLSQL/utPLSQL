# Performance regression suite: reading suites from the cache

Every run, and every listing of suites, starts by reading the suites from the suite cache:
`ut_suite_cache_manager.get_suite_rows` selects the cache rows that the run paths and tags select,
adds the suites above them, and builds the logical suites for the suitepaths.
On a schema with thousands of tests the cost of these statements decides how long a run takes to start.

This suite builds a schema with a large set of generated suites and times `get_suite_rows` for a fixed set of run paths and tag expressions.
Run it before and after a change of the suite cache code, and compare the results with the baseline below.

## What is built

The user `UT3_PERF` owns 300 generated suite packages ([create_perf_suites.sql](create_perf_suites.sql)):

- 10 areas × 10 modules × 3 packages, on suitepaths `perf.areaAA.modMM`.
  The third package of each module is on the suitepath of the first one (`perf.areaAA.modMM.perf_aAA_mMM_p1`), so it is a suite below another package.
- Each package has 3 tests directly in the suite and 3 contexts, each with 7 tests and a nested context with 3 tests: 33 tests.
- Tags: `areaAA` and `pkgN` on the package, `ctxN` on a context, `nested` on a nested context,
  `fast` or `slow` on each test, and `rare` on every 10th test.

That is 300 suites, 1800 contexts, 9900 tests and 111 logical suites (`perf`, the areas and the modules): 12111 suite items, with paths up to 8 levels deep.
The sizes are constants at the top of the script.

[benchmark.sql](benchmark.sql) runs each case 5 times (`c_iterations`) as `UT3_DEVELOP` and prints:

| column      | meaning |
|-------------|---------|
| `acc`       | `skip`: the user can run all packages, so there is no access check; `check`: with the access check |
| `rows`      | suite items returned (suites, contexts, tests, logical suites) |
| `tests`     | tests returned |
| `hash`      | hash of the types and paths of the returned items, in order: a different hash means a different result |
| `best_ms`   | fastest run, in milliseconds |
| `median_ms` | median of the runs: the typical time, not moved by a single slow or fast run |
| `avg_ms`    | average of the runs |
| `worst_ms`  | slowest run; often the first one, which also parses the statements |
| `stddev_ms` | standard deviation of the runs: how much the times vary |

Compare versions by the median.
A difference smaller than about twice the standard deviation can be noise: run the benchmark again before drawing a conclusion.
A median far from the best run means the runs fall into two groups, for example because the statements slow down after the first run in a session (see [Findings](#findings)).

## Files

| file | run as | does |
|------|--------|------|
| [run.sh](run.sh) | | runs the scripts below for `setup`, `benchmark`, `stats` and `drop` |
| [create_perf_user.sql](create_perf_user.sql) | SYS | (re)creates the user `UT3_PERF` |
| [create_perf_suites.sql](create_perf_suites.sql) | UT3_PERF | generates the suite packages and grants EXECUTE on them to `UT3_DEVELOP` |
| [build_suite_cache.sql](build_suite_cache.sql) | UT3_DEVELOP | parses the packages into the suite cache |
| [benchmark.sql](benchmark.sql) | UT3_DEVELOP | times the cases |
| [statement_stats.sql](statement_stats.sql) | SYS | lists the statements that read the suite cache, slowest first |
| [purge_perf_cache.sql](purge_perf_cache.sql) | UT3_DEVELOP | removes `UT3_PERF` from the annotation and suite cache |
| [drop_perf_user.sql](drop_perf_user.sql) | SYS | drops the user `UT3_PERF` |

## Usage

The scripts use the connection settings from `development/env.sh` and need the framework installed in `UT3_DEVELOP` (`development/install.sh`).
`setup` and `drop` drop the user `UT3_PERF`: run them only against a throwaway database.

```bash
# create UT3_PERF with the suite packages and build their suite cache (about a minute)
development/performance-regression-suite/run.sh setup

# time the cases
development/performance-regression-suite/run.sh benchmark

# right after benchmark: the statements that read the suite cache, slowest first
development/performance-regression-suite/run.sh stats

# remove UT3_PERF from the cache and drop the user
development/performance-regression-suite/run.sh drop
```

To compare two versions of the code, install or recompile one version in `UT3_DEVELOP`, run `benchmark`, then do the same with the other version.
The cache of `UT3_PERF` stays valid between the runs, so `setup` is needed only once.
Leave `UT3_PERF` dropped when you are done: its 12111 cache rows make the full test run slower.

`stats` shows the averages since the statements were last parsed.
A statement whose text changed gets a new cursor, but recompiling a package does not reset the cursors of its unchanged statements:
to see the numbers of one version only, flush the shared pool (as SYS: `alter system flush shared_pool`) before `benchmark`.

## Baseline

Suite cache code with all joins on paths done as equality joins (the paths above an item are generated from its path by recursive subqueries),
and with the collections of the cache rows fetched apart from the rows (see [Findings](#findings)).
Oracle AI Database 26ai Free (23.26.2) in Docker on a laptop.
The times depend on the machine, so compare the runs on the same database; the `rows`, `tests` and `hash` columns must not change.

```
case                              acc      rows  tests        hash  best_ms median_ms   avg_ms worst_ms stddev_ms
schema                            skip    12111   9900    97563137      806       822      878     1042        99
schema                            check   12111   9900    97563137      832       846      846      864        14
suitepath perf.area03             skip     1212    990   602595247      140       142      142      143         1
suitepath perf.area0*.mod05       skip     1099    891   446030478      165       168      489     1060       446
package perf_a03_m05_p1           skip       43     33   817417386       54        56       57       59         2
package perf_a03_m05_p3           skip       44     33    81212839       56        57       57       59         1
package perf_a03_m05_p3           check      44     33    81212839       57        57       57       58         1
test perf_a03_m05_p2.t_2_5        skip        6      1   849854145       52        53       53       55         1
tags area03&ctx2&fast             skip      252    150   168547228      720       725      725      731         4
tags !slow                        skip     7311   5100   870089790     1075      1097     1098     1114        15
tags nested&rare                  skip     3111    900    33890466      818       837      835      855        13
tags pkg1&pkg3                    skip     4211   3300  1002031980      907       916      915      921         5
tags !slow                        check    7311   5100   870089790     1117      1134     1138     1156        15
tags pkg2|rare on perf.area03     skip      612    390   691450191      150       152      153      157         3
```

The worst run of `suitepath perf.area0*.mod05` is its first run, which parses the statements.

Expected results of the tag cases, which follow from the generated tags:

- `area03&ctx2&fast`: 30 packages × 5 fast tests in context `c2` = 150 tests.
- `!slow`: 17 fast tests per package × 300 = 5100 tests.
- `pkg1&pkg3`: all 33 tests of the 100 packages `p3`, which inherit `pkg1` from package `p1` above them = 3300 tests.

## Findings

What the benchmark showed about reading the suite cache, worth keeping in mind when changing that code:

- **Joins on paths.** A join with `like` on paths (`c.path like p.path || '.%'`) compares every pair of rows.
  The paths above a row can be generated from its path (remove the last element, repeat), and then joined by equality.
- **Fetching objects with collection attributes.** `select value(c) bulk collect ...` from `ut_suite_cache`,
  or a `ut_suite_cache_row(...)` constructor with the nested table columns, is slow: for 12000 rows it took 2.3 s on the first fetch in a session
  and 8 to 12 s on every later fetch in the same session, whatever the statement (session statistics: about 6 times more `index fetch by key`
  and `rows fetched via callback`). A new cursor does not help; a new session does.
  Fetching the same nested table columns into collection variables (`select c.before_all_list, ... bulk collect into l_before_all, ...`)
  and assigning them to the rows in PL/SQL takes about 0.3 s and does not slow down.
- **The tags column is returned as a locator** (`return as locator` in `ut_suite_cache.sql`). Fetching it slows down in the same way,
  also into a collection variable (16 ms, then 800 ms); `cast(multiset(select ... from table(c.tags)) as ut_varchar2_rows)` does not.
- **`multiset union distinct`** of two collections of 12000 and 2100 numbers took 1.2 s: its time grows with the square of the size.
  A SQL `union` or `distinct` of the same numbers takes a few milliseconds.
