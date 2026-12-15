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
- Each package also has two tests with test cases, directly in the suite:
  - `t_0_4` with two `--%testcase` annotations: 2 tests, `t_0_4[1]` and `t_0_4[2]`, each a row in the suite cache.
  - `t_0_5` with `--%testcasesource(test_cases)`: one row in the suite cache. A run calls the function `test_cases`
    of the package, which returns 3 test cases, and builds 3 tests.
- Tags: `areaAA` and `pkgN` on the package, `ctxN` on a context, `nested` on a nested context,
  `fast` or `slow` on each test, and `rare` on every 10th test. `t_0_4` is `slow` and `t_0_5` `fast`, with all their test cases.

That is 300 suites, 1800 contexts and 111 logical suites (`perf`, the areas and the modules), with paths up to 8 levels deep.
The suite cache has 10800 tests (36 per package), so 13011 suite items.
A run of all packages has 11400 tests (38 per package), so 13611 suite items.
The sizes are constants at the top of the script.

Versions of utPLSQL before `--%testcase` and `--%testcasesource` ignore these annotations, with a warning,
and build `t_0_4` and `t_0_5` as one test each. Their `items`, `tests` and `hash` differ from those of the current version.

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

`get_suite_rows` exists only in recent versions. To compare with older ones, [benchmark_run_start.sql](benchmark_run_start.sql) times
`ut_suite_manager.configure_execution_by_path` for the same cases: the step of `ut.run` that builds the suites to run,
from checking that the cache is up to date to the suite objects ready to execute. That is the wait before the first test starts.
It prints the same columns, without `acc` (the framework decides on the access check),
and with `items` instead of `rows`: the suite items built, counted depth first. Its hash is not comparable with the hash of `benchmark`.

## Files

| file | run as | does |
|------|--------|------|
| [run.sh](run.sh) | | runs the scripts below for `setup`, `benchmark`, `run_start`, `grant`, `stats` and `drop` |
| [create_perf_user.sql](create_perf_user.sql) | SYS | (re)creates the user `UT3_PERF` |
| [create_perf_suites.sql](create_perf_suites.sql) | UT3_PERF | generates the suite packages and grants EXECUTE on them to `UT3_DEVELOP` |
| [build_suite_cache.sql](build_suite_cache.sql) | UT3_DEVELOP | parses the packages into the suite cache |
| [benchmark.sql](benchmark.sql) | UT3_DEVELOP | times the cases |
| [benchmark_run_start.sql](benchmark_run_start.sql) | framework schema | times the start of a run for the same cases, in any version of utPLSQL |
| [grant_perf_suites.sql](grant_perf_suites.sql) | UT3_PERF | grants EXECUTE on the suite packages to another framework schema |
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

# time the start of a run for the same cases, 5 runs per case (the number is optional)
development/performance-regression-suite/run.sh run_start 5

# right after benchmark: the statements that read the suite cache, slowest first
development/performance-regression-suite/run.sh stats

# remove UT3_PERF from the cache and drop the user
development/performance-regression-suite/run.sh drop
```

To compare two versions of the code, install or recompile one version in `UT3_DEVELOP`, run `benchmark`, then do the same with the other version.
The cache of `UT3_PERF` stays valid between the runs, so `setup` is needed only once.

To compare with another installation of utPLSQL in the same database, for example a released version in schema `UT3_V323`
(installed with `create_utplsql_owner.sql` and `install.sql` of that version, without public synonyms),
set `FRAMEWORK_SCHEMA` and `FRAMEWORK_PASSWORD`, run `grant` once to grant it the suite packages and build its cache, then `run_start`:

```bash
FRAMEWORK_SCHEMA=ut3_v323 FRAMEWORK_PASSWORD=ut3 development/performance-regression-suite/run.sh grant
FRAMEWORK_SCHEMA=ut3_v323 FRAMEWORK_PASSWORD=ut3 development/performance-regression-suite/run.sh run_start 5
```
Leave `UT3_PERF` dropped when you are done: its 13011 cache rows make the full test run slower.

`stats` shows the averages since the statements were last parsed.
A statement whose text changed gets a new cursor, but recompiling a package does not reset the cursors of its unchanged statements:
to see the numbers of one version only, flush the shared pool (as SYS: `alter system flush shared_pool`) before `benchmark`.

## Baseline

Suite cache code with all joins on paths done as equality joins (the paths above an item are generated from its path by recursive subqueries),
and with the collections of the cache rows fetched apart from the rows (see [Findings](#findings)),
with `--%testcase` and `--%testcasesource`, and with the expansion of `--%testcasesource` tests made fast (see [Findings](#findings)).
Oracle AI Database 26ai Free (23.26.2) in Docker on a laptop.
The times depend on the machine, so compare the runs on the same database; the `rows`, `items`, `tests` and `hash` columns must not change.

`benchmark`:

```
case                              acc      rows  tests        hash  best_ms median_ms   avg_ms worst_ms stddev_ms
schema                            skip    13011  10800    62888546     1013      1074     1136     1313       131
schema                            check   13011  10800    62888546     1050      1071     1069     1082        13
suitepath perf.area03             skip     1302   1080   443792781      159       162      163      171         5
suitepath perf.area0*.mod05       skip     1180    972   907759607      180       182      184      189         4
package perf_a03_m05_p1           skip       46     36   821433911       46        48       48       51         2
package perf_a03_m05_p3           skip       47     36   336642957       46        48       49       51         2
package perf_a03_m05_p3           check      47     36   336642957       46        49       49       50         2
test perf_a03_m05_p2.t_2_5        skip        6      1   849854145       44        46       46       47         1
testcase perf_a03_m05_p2.t_0_4    skip        6      2   617043067       44        46       46       49         2
testcase ...t_0_4[2]              skip        5      1   832520948       44        45       46       50         2
source perf_a03_m05_p2.t_0_5      skip        5      1   986428215       44        45       45       47         1
source ...t_0_5[2]                skip        5      1   986428215       43        45       46       49         2
tags area03&ctx2&fast             skip      252    150   168547228      816       828      829      850        13
tags !slow                        skip     7611   5400   401895178     1274      1289     1296     1326        21
tags nested&rare                  skip     3111    900    33890466      949       951      952      958         4
tags pkg1&pkg3                    skip     4511   3600   578494417     1041      1074     1070     1083        16
tags !slow                        check    7611   5400   401895178     1323      1333     1338     1362        15
tags pkg2|rare on perf.area03     skip      642    420   241844070      170       174      174      175         2
```

The suite cache has a single row for a test with `--%testcasesource`, so `source ...t_0_5[2]` returns the same rows as `source perf_a03_m05_p2.t_0_5`.

`run_start 5`, where each test with `--%testcasesource` calls its function and is replaced by its 3 test cases:

```
case                                items  tests        hash  best_ms median_ms   avg_ms worst_ms stddev_ms
schema                              13611  11400   340752343     7231      7270     7504     8403       505
suitepath perf.area03                1362   1140   412855045      783       800      799      814        14
suitepath perf.area0*.mod05          1234   1026   488337980      779       792      801      845        27
package perf_a03_m05_p1                48     38   155348106       94        96       99      107         6
package perf_a03_m05_p3                49     38   837629286       96        98      100      109         5
test perf_a03_m05_p2.t_2_5              6      1   876301656       69        73       73       76         3
testcase perf_a03_m05_p2.t_0_4          6      2   218836157       70        70       70       72         1
testcase ...t_0_4[2]                    5      1    21965569       68        71       71       73         2
source perf_a03_m05_p2.t_0_5            7      3   178905327       73        79       78       81         3
source ...t_0_5[2]                      5      1  1056141940       75        76       76       78         1
tags area03&ctx2&fast                 252    150   487430298      992      1011     1009     1020        11
tags !slow                           8211   6000   683038920     5162      5291     5298     5494       122
tags nested&rare                     3111    900   584486553     2103      2111     2115     2132        11
tags pkg1&pkg3                       4711   3800   701602842     3493      3530     3556     3620        55
tags pkg2|rare on perf.area03         662    440   776973394      476       479      481      490         5
```

## Before and after: expanding `--%testcasesource` tests

`run_start 5` before the fixes described in [Findings](#findings) (commit cdec72c7), on the same database and with the same results (`items`, `tests`, `hash`).
Medians, before and after:

| case                              | before  | after   | faster |
|-----------------------------------|--------:|--------:|-------:|
| schema                            |  50.2 s |   7.3 s |   6.9× |
| suitepath perf.area03             |  3.74 s |  0.80 s |   4.7× |
| suitepath perf.area0*.mod05       |  3.41 s |  0.79 s |   4.3× |
| package perf_a03_m05_p1           |  185 ms |   96 ms |   1.9× |
| package perf_a03_m05_p3           |  191 ms |   98 ms |   1.9× |
| test perf_a03_m05_p2.t_2_5        |   73 ms |   73 ms |   1.0× |
| testcase perf_a03_m05_p2.t_0_4    |   73 ms |   70 ms |   1.0× |
| testcase ...t_0_4[2]              |   73 ms |   71 ms |   1.0× |
| source perf_a03_m05_p2.t_0_5      |  163 ms |   79 ms |   2.1× |
| source ...t_0_5[2]                |  162 ms |   76 ms |   2.1× |
| tags area03&ctx2&fast             |  1.02 s |  1.01 s |   1.0× |
| tags !slow                        |  45.8 s |   5.3 s |   8.7× |
| tags nested&rare                  |  3.05 s |  2.11 s |   1.4× |
| tags pkg1&pkg3                    |  14.5 s |   3.5 s |   4.1× |
| tags pkg2\|rare on perf.area03    |  1.51 s |  0.48 s |   3.1× |

`benchmark` doesn't call the `--%testcasesource` functions, and its times didn't change.

Expected results of the tag cases, which follow from the generated tags:

- `area03&ctx2&fast`: 30 packages × 5 fast tests in context `c2` = 150 tests.
- `!slow`: 17 fast tests and `t_0_5` per package: 18 × 300 = 5400 tests in `benchmark`; with the 3 test cases of `t_0_5`, 20 × 300 = 6000 tests in `run_start`.
- `pkg1&pkg3`: all tests of the 100 packages `p3`, which inherit `pkg1` from package `p1` above them: 36 × 100 = 3600 tests in `benchmark`, 38 × 100 = 3800 in `run_start`.

## Before and after: the develop branch

`benchmark` on the suite cache code of the `develop` branch (commit 7d7dcf59), on the same database.
This comparison and the next one were measured before the tests with test cases were added to the generated packages (33 tests per package, 12111 suite items),
so their `rows`, `items`, `tests` and `hash` differ from the current baseline. The results were the same in all versions compared.
"Baseline" in these two comparisons is the suite cache code of that time, before `--%testcase` and `--%testcasesource`, measured on those suites.

```
case                              acc      rows  tests        hash  best_ms median_ms   avg_ms worst_ms stddev_ms
schema                            skip    12111   9900    97563137    96926    102861   102064   105087      3065
schema                            check   12111   9900    97563137    97259    102700   101893   104188      2687
suitepath perf.area03             skip     1212    990   602595247     8818      9030     9653    10799      1042
suitepath perf.area0*.mod05       skip     1099    891   446030478     7967      8116     8443     9958       849
package perf_a03_m05_p1           skip       43     33   817417386      302       305      307      316         6
package perf_a03_m05_p3           skip       44     33    81212839      326       328      330      337         5
package perf_a03_m05_p3           check      44     33    81212839      329       330      330      333         2
test perf_a03_m05_p2.t_2_5        skip        6      1   849854145       24        24       25       26         1
tags area03&ctx2&fast             skip      252    150   168547228   432619    433041   435646   440115      3808
tags !slow                        skip     7311   5100   870089790   425837    482070   469822   495205     27458
tags nested&rare                  skip     3111    900    33890466   450325    474751   471956   484353     13899
tags pkg1&pkg3                    skip     4211   3300  1002031980   457155    480863   476764   484700     11136
tags !slow                        check    7311   5100   870089790   441946    445878   445866   452164      4053
tags pkg2|rare on perf.area03     skip      612    390   691450191    34919     35749    35695    36868       767
```

Medians, `develop` against the baseline:

| case                              | acc   | develop  | baseline | faster |
|-----------------------------------|-------|---------:|---------:|-------:|
| schema                            | skip  | 102.9 s  | 0.82 s   | 125×   |
| schema                            | check | 102.7 s  | 0.85 s   | 121×   |
| suitepath perf.area03             | skip  | 9.0 s    | 0.14 s   | 64×    |
| suitepath perf.area0*.mod05       | skip  | 8.1 s    | 0.17 s   | 48×    |
| package perf_a03_m05_p1           | skip  | 305 ms   | 56 ms    | 5.4×   |
| package perf_a03_m05_p3           | skip  | 328 ms   | 57 ms    | 5.8×   |
| package perf_a03_m05_p3           | check | 330 ms   | 57 ms    | 5.8×   |
| test perf_a03_m05_p2.t_2_5        | skip  | 24 ms    | 53 ms    | 0.5×   |
| tags area03&ctx2&fast             | skip  | 433 s    | 0.73 s   | 597×   |
| tags !slow                        | skip  | 482 s    | 1.10 s   | 439×   |
| tags nested&rare                  | skip  | 475 s    | 0.84 s   | 567×   |
| tags pkg1&pkg3                    | skip  | 481 s    | 0.92 s   | 525×   |
| tags !slow                        | check | 446 s    | 1.13 s   | 393×   |
| tags pkg2\|rare on perf.area03    | skip  | 35.7 s   | 0.15 s   | 235×   |

Building the suite cache of `UT3_PERF` (`setup`, which parses the annotations and reads the suites once) took 1 min 44 s with `develop` and 11 s with the baseline.

## Before and after: v3.2.3 and develop, from the start of a run

`run_start` with the last release, v3.2.3 (tag `v.3.2.3`, installed in schema `UT3_V323` as described in [Usage](#usage), without the DDL trigger, so it checks the timestamps of the packages on each run),
the `develop` branch (one run per case, as its tag cases take 8 minutes each) and the baseline, on the same database.
All three versions were installed with `plsql_optimize_level=0`, as `development/install.sh` does. All three build the same suites (`items`, `tests` and `hash` are equal).

v3.2.3:

```
case                                items  tests        hash  best_ms median_ms   avg_ms worst_ms stddev_ms
schema                              12111   9900   548115768    13983     14610    14708    15445       557
suitepath perf.area03                1212    990   422125802      783       869      878     1005        87
suitepath perf.area0*.mod05          1099    891   818857847    20769     21224    21258    21612       356
package perf_a03_m05_p1                43     33   274840469       69        69       71       78         4
package perf_a03_m05_p3                44     33    49052760       70        71       71       72         1
test perf_a03_m05_p2.t_2_5              6      1   876301656       44        46       45       47         1
tags area03&ctx2&fast                 252    150   487430298    38812     38987    39193    39824       432
tags !slow                           7311   5100   178598086   107175    107559   108404   112077      2062
tags nested&rare                     3111    900   584486553    53071     53238    53286    53678       232
tags pkg1&pkg3                       4211   3300   478899732    87237     89262    89123    90480      1213
tags pkg2|rare on perf.area03         612    390    64331921     1721      1747     1749      1774        21
```

develop:

```
case                                items  tests        hash  best_ms median_ms   avg_ms worst_ms stddev_ms
schema                              12111   9900   548115768   101291    101291   101291   101291         0
suitepath perf.area03                1212    990   422125802     9906      9906     9906     9906         0
suitepath perf.area0*.mod05          1099    891   818857847     9143      9143     9143     9143         0
package perf_a03_m05_p1                43     33   274840469      379       379      379      379         0
package perf_a03_m05_p3                44     33    49052760      412       412      412      412         0
test perf_a03_m05_p2.t_2_5              6      1   876301656       69        69       69       69         0
tags area03&ctx2&fast                 252    150   487430298   455605    455605   455605   455605         0
tags !slow                           7311   5100   178598086   456074    456074   456074   456074         0
tags nested&rare                     3111    900   584486553   452077    452077   452077   452077         0
tags pkg1&pkg3                       4211   3300   478899732   458952    458952   458952   458952         0
tags pkg2|rare on perf.area03         612    390    64331921    36824     36824    36824    36824         0
```

Baseline:

```
case                                items  tests        hash  best_ms median_ms   avg_ms worst_ms stddev_ms
schema                              12111   9900   548115768     4580      4695     4870     5663       448
suitepath perf.area03                1212    990   422125802      537       544      543      546         4
suitepath perf.area0*.mod05          1099    891   818857847      527       530      535      554        11
package perf_a03_m05_p1                43     33   274840469      105       105      106      107         1
package perf_a03_m05_p3                44     33    49052760      105       107      109      118         5
test perf_a03_m05_p2.t_2_5              6      1   876301656       92        94       98      112         8
tags area03&ctx2&fast                 252    150   487430298      886       924      918      933        18
tags !slow                           7311   5100   178598086     3297      3335     3345     3386        37
tags nested&rare                     3111    900   584486553     1895      1926     1933     1975        29
tags pkg1&pkg3                       4211   3300   478899732     2347      2388     2392     2480        53
tags pkg2|rare on perf.area03         612    390    64331921      381       393      396      422        16
```

Medians, and how many times faster the baseline is:

| case                              | v3.2.3  | develop | baseline | faster than v3.2.3 | faster than develop |
|-----------------------------------|--------:|--------:|---------:|-------------------:|--------------------:|
| schema                            | 14.6 s  | 101.3 s | 4.7 s    | 3.1×               | 22×                 |
| suitepath perf.area03             | 0.87 s  | 9.9 s   | 0.54 s   | 1.6×               | 18×                 |
| suitepath perf.area0*.mod05       | 21.2 s  | 9.1 s   | 0.53 s   | 40×                | 17×                 |
| package perf_a03_m05_p1           | 69 ms   | 379 ms  | 105 ms   | 0.7×               | 3.6×                |
| package perf_a03_m05_p3           | 71 ms   | 412 ms  | 107 ms   | 0.7×               | 3.9×                |
| test perf_a03_m05_p2.t_2_5        | 46 ms   | 69 ms   | 94 ms    | 0.5×               | 0.7×                |
| tags area03&ctx2&fast             | 39.0 s  | 455.6 s | 0.92 s   | 42×                | 493×                |
| tags !slow                        | 107.6 s | 456.1 s | 3.3 s    | 32×                | 137×                |
| tags nested&rare                  | 53.2 s  | 452.1 s | 1.9 s    | 28×                | 235×                |
| tags pkg1&pkg3                    | 89.3 s  | 459.0 s | 2.4 s    | 37×                | 192×                |
| tags pkg2\|rare on perf.area03    | 1.75 s  | 36.8 s  | 0.39 s   | 4.4×               | 94×                 |

For the whole schema, reading the cache (`benchmark`) takes 0.8 s of the 4.7 s; the rest is building the suite objects from the rows.
Building the suite cache of `UT3_PERF` (`grant` / `setup`) took 14 s with v3.2.3, 1 min 44 s with `develop` and 11 s with the baseline.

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
- **Nested tables returned as locators.** A nested table column was stored `return as locator` and slowed down in the same way when fetched,
  also into a collection variable: for 12000 rows, 15 ms on the first fetch in a session and about 300 ms on every later one.
  Stored `return as value` (the default), the same fetch takes about 25 ms every time, and NULL collections stay NULL.
  All nested table columns of `ut_suite_cache`, `tags` included, are now stored as values and fetched directly.
- **`multiset union distinct`** of two collections of 12000 and 2100 numbers took 1.2 s: its time grows with the square of the size.
  A SQL `union` or `distinct` of the same numbers takes a few milliseconds.
- **Correlated subqueries on `all_arguments`.** Checking that a `--%testcasesource` function can be called without arguments
  read `all_arguments` once for the return value and again, in a correlated `not exists`, for the required arguments: about 90 ms per function,
  38 s of the 50 s that `run_start` took for the whole schema (300 functions; DBMS_HPROF).
  Reading the arguments of the function once and counting the required ones per overload with an analytic `count` takes about 6 ms.
  Better still, the metadata isn't needed for a function that can be called: the function is now called first,
  and its arguments and return type are read only when the call doesn't compile, to explain why.
  The names of the parameters of the test, read from `all_arguments` too (about 2 ms per test),
  are read only when the description of the test refers to values by name, e.g. `{a_value}`.
- **Copying suite items.** Replacing the tests with a `--%testcasesource` by their test cases went through the whole tree of suite objects,
  and every `treat` and assignment of a suite copies the suite with all items below it (about 2.5 s for the whole schema).
  The tree is now changed in place, only in the suites above such tests, and the items of a suite are rebuilt only when it has such a test itself.
  Runs without `--%testcasesource` tests skip this step.
