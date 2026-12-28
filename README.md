# ctltest_demo

This repo shows how to test CTL code with a program called `ctltest`. It is
written for people who know CTL but have never used a testing tool.

## What is a test?

A test calls one of your CTL functions with values you pick, then checks that
the answer is the one you expect. You write it once and can run it as often as
you like. If a later change breaks something, a test fails and tells you what.

Tests are written in small text files. You don't need to know C++ or Python.
Here is one:

```yaml
- id: clamp_raises_a_low_value
  function: OT_Utilities::clamp_f
  inputs: { x: -2.5, lo: 0.0, hi: 1.0 }
  oracle: { inline: { return: 0.0 } }
```

It says: call `clamp_f` with `x = -2.5`, `lo = 0.0` and `hi = 1.0`, and expect
to get back `0.0`. (`oracle` is ctltest's word for "the right answer", and
`inline` means the answer is written right there.)

## Run the tests

**Step 1.** Install what CTL needs.

On a Mac with [Homebrew](https://brew.sh):

```bash
brew install cmake openexr imath yaml-cpp
```

On Ubuntu 24.04:

```bash
sudo apt-get install git build-essential cmake libtiff-dev libimath-dev libopenexr-dev libyaml-cpp-dev
```

**Step 2.** Run this from the top folder of the repo:

```bash
./run_tests.sh
```

The first run downloads and builds `ctltest`, which can take a few minutes.
Everything goes in a folder called `build/`. After that, it only takes a moment.

You should see a list like this for each file, with every line marked `PASS`:

```
ctltest: OT_Utilities -- 16 cases
  [PASS] clamp_keeps_a_value_in_range -- A value between lo and hi comes back unchanged.  (205 us)
  [PASS] clamp_raises_a_low_value  (155 us)
  ...
summary: 16/16 passed
```

You can also run fewer tests:

```bash
./run_tests.sh tests/OT_Hue_test.yaml          # one file
./run_tests.sh --filter clamp tests/           # one test by name, or every row if it is a table
./run_tests.sh --filter 'clamp*' tests/        # every test whose name starts with "clamp"
```

## Make a test fail

This is the quickest way to see how it works. Open
[`tests/OT_Utilities_test.yaml`](tests/OT_Utilities_test.yaml), find the first
test, and change `return: 0.42` to `return: 0.5`. Run the tests again:

```
  [FAIL] clamp_keeps_a_value_in_range -- A value between lo and hi comes back unchanged.  (326 us)
      at return: expected 0.5, got 0.42 [abs=8.000e-02 rel=1.600e-01 ulp=2684355] (tol: test.tolerance)
```

The second line tells you which value was wrong, what the test expected, and
what the function really gave. `abs=8.000e-02` is the size of the error, 0.08.

Change it back to `0.42` and the test passes again.

## Test many values at once

You often want to try one function with several sets of values. Put them in a
table, with one set per row. List the inputs first, then the expected answer:

```yaml
- id: clamp
  function: OT_Utilities::clamp_f
  table:
    inputs:  [x, lo, hi]
    outputs: [return]
    rows:
      #  x     lo   hi   expected
      - [-2.5, 0.0, 1.0, 0.0]
      - [0.42, 0.0, 1.0, 0.42]
      - [2.5,  0.0, 1.0, 1.0]
```

Each row counts as its own test. They are named `clamp[0]`, `clamp[1]` and
`clamp[2]`, counting from 0, and the results show the inputs of each row. To run
just the last one, use `--filter 'clamp[2]'`.

## Write your own

Make a file whose name ends in `.yaml`, next to your CTL file. This is a
complete one. Change the names and numbers to match your function:

```yaml
version: 1
suite: my_first_tests

modules:
  - MyModule              # loads MyModule.ctl

module_paths:
  - .                     # look in the same folder as this file

defaults:
  tolerance:
    abs: 1.0e-6           # how far off an answer may be and still pass

tests:
  - id: doubles_the_input
    function: MyModule::double_it
    inputs: { x: 1.5 }
    oracle: { inline: { return: 3.0 } }
```

Then run it with `./run_tests.sh path/to/your_file.yaml`.

Indentation matters in these files. Use spaces, not tabs, and line everything up as
shown.

## Which example should I look at?

Start with the first file and go down the list. Each one adds something new.

| I want to... | Look at |
|---|---|
| Learn the basics and use a table | [`OT_Utilities_test.yaml`](tests/OT_Utilities_test.yaml) |
| Keep a long list of values in CSV files, or test `half` functions | [`OT_Encoding_test.yaml`](tests/OT_Encoding_test.yaml) |
| Test a function with several outputs, or one that takes a struct | [`OT_Colorspace_test.yaml`](tests/OT_Colorspace_test.yaml) |
| Test a function that returns a struct, or note a problem I can't fix yet | [`OT_Hue_test.yaml`](tests/OT_Hue_test.yaml) |
| Test a CTL file that imports another one | [`OT_DisplayP3_test.yaml`](tests/OT_DisplayP3_test.yaml) |
| Find out when a big set of answers changes | [`OT_Tonescale_test.yaml`](tests/OT_Tonescale_test.yaml) |
| Compare a whole image with a reference image | [`OT_OutputTransform_test.yaml`](tests/OT_OutputTransform_test.yaml) |
| Use a loop, or check a value partway through | [`test_OT_Properties.ctl`](tests/test_OT_Properties.ctl) and [`its list`](tests/test_OT_Properties_suite.yaml) |

## How close is close enough?

Computers round decimal numbers, so an answer is rarely exact. `tolerance` says
how much error to accept. There are three ways to write it:

| Write | It means | Good for |
|---|---|---|
| `abs: 1.0e-6` | Off by no more than 0.000001 | Most tests. Start here. |
| `rel: 1.0e-6` | Off by no more than one part in a million of the expected answer | Large numbers |
| `ulp: 2` | Off by no more than 2 float steps, where a step is the gap to the next number a float can store | Answers that should be almost exact |

Two rules to remember:

- **Meeting any one limit is enough.** With both `abs` and `ulp` set, an answer
  passes if it meets either.
- **A test keeps the limits from `defaults`** unless it sets the same one itself.
  To use only `ulp`, turn the other one off: `{ abs: 0.0, ulp: 2 }`.

## If something goes wrong

| Message | What to do |
|---|---|
| `unknown key 'tolerence' in test` | A word is misspelled. The message gives the line number and the words you can use. |
| `table row 4 has 3 values, expected 4` | That row is missing a value. Rows count from 0, so row 4 is the fifth. |
| `no value supplied for required input 'lo'` | An input is missing, or its name doesn't match the CTL. |
| `expected <unmentioned; ...>` | The function has an output your test doesn't mention. Add it to the expected answers. |
| `Cannot find CTL module` | Check the names under `modules` and the folders under `module_paths`. |
| `no test id matches 'clmap'` | No test has the name you gave to `--filter`. |

## Words you will see

| Word | Meaning |
|---|---|
| test, or case | One check of one function |
| suite | All the tests in one file |
| `id` | The name of a test |
| `oracle` | The right answer, or where to find it |
| `tolerance` | How far off an answer may be and still pass |
| snapshot | Answers saved from an earlier run, to compare against later |
| known failure | A test for a problem you know about but have not fixed |

## What is in this repo

```
run_tests.sh        runs the tests
ctl/                the CTL code being tested: a small, simplified Output Transform
tests/              the tests
  references/       images used by the image test
  snapshots/        saved answers used by the snapshot test
scripts/            builds ctltest, and makes the reference images
.github/            runs the tests on GitHub after every push
```

## Looking after this demo

**If you change the tonescale on purpose**, save new answers for the snapshot
test:

```bash
./run_tests.sh --update-snapshots tests/OT_Tonescale_test.yaml
```

**If you change the output transform on purpose**, make the same change in
`scripts/build_reference_exr.py`, then make new reference images. This needs
Python with the `numpy` and `OpenEXR` packages:

```bash
python3 scripts/build_reference_exr.py
```

**To use a newer version of ctltest**, change `CTL_REF` in
`scripts/build_ctltest.sh`. Your computer and GitHub both use that file.

## Where ctltest comes from

`ctltest` is not part of CTL yet. It is proposed in
[pull request 200](https://github.com/aces-aswf/CTL/pull/200). This demo uses a
branch that adds tables on top of it,
[`feature/module-test-table`](https://github.com/aforsythe/CTL/tree/feature/module-test-table).

The full documentation is more technical than this page:

- [Quickstart](https://github.com/aforsythe/CTL/blob/feature/module-test-table/moduletest/docs/QUICKSTART.md)
- [Everything you can write in a test file](https://github.com/aforsythe/CTL/blob/feature/module-test-table/moduletest/docs/YAML_SCHEMA.md)
- [More about tolerance](https://github.com/aforsythe/CTL/blob/feature/module-test-table/moduletest/docs/TOLERANCE.md)
- [Command-line options](https://github.com/aforsythe/CTL/blob/feature/module-test-table/moduletest/docs/CLI.md)
- [Functions for tests written in CTL](https://github.com/aforsythe/CTL/blob/feature/module-test-table/moduletest/docs/TESTKIT_API.md)

## License

Apache-2.0. See [LICENSE](./LICENSE).
