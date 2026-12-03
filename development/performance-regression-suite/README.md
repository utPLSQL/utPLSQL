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

[benchmark.sql](benchmark.sql) runs each case 3 times as `UT3_DEVELOP` and prints:

| column    | meaning |
|-----------|---------|
| `acc`     | `skip`: the user can run all packages, so there is no access check; `check`: with the access check |
| `rows`    | suite items returned (suites, contexts, tests, logical suites) |
| `tests`   | tests returned |
| `hash`    | hash of the types and paths of the returned items, in order: a different hash means a different result |
| `best_ms` | fastest run, in milliseconds |
| `avg_ms`  | average of the runs, in milliseconds; the first run of a case includes parsing |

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
Recompiling the framework packages makes the statements parse again, so recompile before `benchmark` to see the numbers of one version only.

## Baseline

Suite cache code with all joins on paths done as equality joins: the paths above an item are generated from its path by recursive subqueries.
Oracle AI Database 26ai Free (23.26.2) in Docker on a laptop; the cache was built in 14 seconds.
The times depend on the machine, so compare the runs on the same database; the `rows`, `tests` and `hash` columns must not change.

```
case                              acc      rows  tests        hash  best_ms   avg_ms
schema                            skip    12111   9900    97563137     5743    10360
schema                            check   12111   9900    97563137     5542    10272
suitepath perf.area03             skip     1212    990   602595247      167      171
suitepath perf.area0*.mod05       skip     1099    891   446030478      184      187
package perf_a03_m05_p1           skip       43     33   817417386       52       52
package perf_a03_m05_p3           skip       44     33    81212839       51       53
package perf_a03_m05_p3           check      44     33    81212839       52       54
test perf_a03_m05_p2.t_2_5        skip        6      1   849854145       49       50
tags area03&ctx2&fast             skip      252    150   168547228     2065     2555
tags !slow                        skip     7311   5100   870089790     2442     5074
tags nested&rare                  skip     3111    900    33890466     2220     2227
tags pkg1&pkg3                    skip     4211   3300  1002031980     2301     2767
tags !slow                        check    7311   5100   870089790     2482     5086
tags pkg2|rare on perf.area03     skip      612    390   691450191      172      175
```

Expected results of the tag cases, which follow from the generated tags:

- `area03&ctx2&fast`: 30 packages × 5 fast tests in context `c2` = 150 tests.
- `!slow`: 17 fast tests per package × 300 = 5100 tests.
- `pkg1&pkg3`: all 33 tests of the 100 packages `p3`, which inherit `pkg1` from package `p1` above them = 3300 tests.

For comparison, the earlier version, which matched the items above a row with `like` on the paths,
took about 49 seconds for the whole schema, 4.6 seconds for `perf.area03` and 90 seconds for each tag case on the same database,
and returned no tests for `area03&ctx2&fast` and `pkg1&pkg3`.
A single test took about 29 ms, against about 50 ms in the baseline: reading a few items has a higher fixed cost now.
