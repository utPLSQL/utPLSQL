#!/bin/bash
set -e

#goto git root directory
git rev-parse && cd "$(git rev-parse --show-toplevel)"
. ./development/env.sh
+set -v
cd test

time . ./install_tests.sh
time . ./run_tests.sh
