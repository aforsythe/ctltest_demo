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

## Ways to give the right answer

Every test needs to know the right answer. There are six ways to give it. Most
tests need only the first two.

| Way | Use it when | Example |
|---|---|---|
| [`inline`](#inline-write-the-answer-in-the-test) | You know the answer, and it is short enough to type | [`OT_Utilities_test.yaml`](tests/OT_Utilities_test.yaml) |
| [`table`](#table-many-sets-of-values) | You want to try one function with several sets of values | [`OT_Utilities_test.yaml`](tests/OT_Utilities_test.yaml) |
| [`csv`](#csv-a-long-list-of-values) | You have a long list of values from a spreadsheet or a script | [`OT_Encoding_test.yaml`](tests/OT_Encoding_test.yaml) |
| [`exr`](#exr-a-whole-image) | You have a reference image you trust | [`OT_OutputTransform_test.yaml`](tests/OT_OutputTransform_test.yaml) |
| [`snapshot`](#snapshot-has-anything-changed) | You want to know if a large set of numbers ever changes | [`OT_Tonescale_test.yaml`](tests/OT_Tonescale_test.yaml) |
| [Written in CTL](#tests-written-in-ctl) | You need a loop, or want to check a rule | [`test_OT_Properties.ctl`](tests/test_OT_Properties.ctl) |

Try to get the right answer from somewhere other than the function you are
testing: work it out by hand, in a spreadsheet, or in another language. If you
copy it from the function's own output, the test can not tell you that the answer
was wrong all along.

### `inline`: write the answer in the test

**Use it when** you know the answer and it is short. Start with this one.

*A value of -2.5, limited to the range 0 to 1, should give 0.*

```yaml
- id: clamp_raises_a_low_value
  function: OT_Utilities::clamp_f
  inputs: { x: -2.5, lo: 0.0, hi: 1.0 }
  oracle: { inline: { return: 0.0 } }
```

### `table`: many sets of values

**Use it when** you want to try one function with several sets of values, such as
the ends of a range, the middle, and values outside it.

*Check a value that is too low, one in range, and one that is too high.*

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

Each row lists the inputs, then the expected answer. A table takes the place of
`inputs` and `oracle`.

Each row counts as its own test. They are named `clamp[0]`, `clamp[1]` and
`clamp[2]`, counting from 0, and the results show the inputs of each row. To run
just the last one, use `--filter 'clamp[2]'`.

### `csv`: a long list of values

**Use it when** you have a long list, or the values come from a spreadsheet, a
measurement, or a script. For a short list, a table is easier to read.

*I worked out points along the sRGB curve in Python. Does the CTL give the same
ones?*

```yaml
- id: linear_to_srgb_from_csv
  mode: sweep                       # "sweep" means: read the values from CSV files
  function: OT_Encoding::linear_to_srgb
  sweep:
    inputs: OT_Encoding_inputs.csv
  oracle:
    csv: OT_Encoding_expected.csv
```

The first line of each file names the columns. After that, the first row of inputs
goes with the first row of expected answers, and so on.

### `exr`: a whole image

**Use it when** you have a reference image you trust, from another program, an
earlier release, or a published standard.

*Run a test chart through the output transform. Does it match the reference?*

```yaml
- id: color_patches
  mode: image                       # "image" means: read the values from an image
  function: OT_OutputTransform::output_transform_pixel
  image:
    input: references/macbeth_rec709_src.exr
    input_channels:  { R: R, G: G, B: B }                 # CTL input: image channel
    output_channels: { R: R_out, G: G_out, B: B_out }     # image channel: CTL output
  oracle:
    exr: references/macbeth_rec709_ref.exr
```

An image tells you that something is wrong, but not why. Add a small table that
tests a few single pixels too.

### `snapshot`: has anything changed?

A snapshot is a file of answers saved from an earlier run.

**Use it when** there are too many numbers to type, or you are about to tidy up
some code and want to know if its answers change.

*This function gives 256 numbers. We checked the curve once. Tell me if it ever
changes.*

```yaml
- id: sdr_curve_has_not_changed
  function: OT_Tonescale::sample_lut_256
  inputs:
    p: { exposure: 1.0, white_point: 4.0, shoulder: 0.25 }
    x_min: 0.0
    x_max: 4.0
  oracle:
    snapshot:
      path: snapshots/sdr_lut_256.yaml
      writable: true                # allows --update-snapshots to replace the file
```

To save the answers for a new test the first time, run:

```bash
./run_tests.sh --update-snapshots --allow-new-snapshots path/to/your_file.yaml
```

A snapshot can not tell you that the saved answers were right, only that they are
different now. Check them before you save them.

### Tests written in CTL

**Use this when** you need a loop, you want to check a rule and not exact numbers,
or you want to look at a value partway through a calculation.

*A brighter input should never give a darker output.*

```ctl
float curr = OT_Tonescale::tonescale(x, p);
testkit::expect_true(curr >= prev);
```

The CTL code does the checking, so there is no `oracle`. A
[short YAML file](tests/test_OT_Properties_suite.yaml) lists which CTL tests to
run.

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

## More examples

These show how to handle different kinds of functions:

| I want to... | Look at |
|---|---|
| Test a function with several outputs, or one that takes a struct | [`OT_Colorspace_test.yaml`](tests/OT_Colorspace_test.yaml) |
| Test a function that returns a struct | [`OT_Hue_test.yaml`](tests/OT_Hue_test.yaml) |
| Keep a test for a problem I can't fix yet | [`OT_Hue_test.yaml`](tests/OT_Hue_test.yaml) |
| Test a `half` function | [`OT_Encoding_test.yaml`](tests/OT_Encoding_test.yaml) |
| Test a CTL file that imports another one | [`OT_DisplayP3_test.yaml`](tests/OT_DisplayP3_test.yaml) |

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
| `'...' has no input named 'low'` | The name of an input is misspelled. The message lists the right names. |
| `no value supplied for required input 'lo'` | An input is missing. |
| `expected a whole number` | The CTL input is an `int`, so it can't hold a number like `3.7`. |
| `expected a number, true or false` | There is text where a number should be, such as `0,5`. |
| `expected <unmentioned; ...>` | The function has an output your test doesn't mention. Add it to the expected answers. |
| `Cannot find CTL module` | Check the names under `modules` and the folders under `module_paths`. |
| `no test id matches 'clmap'` | No test has the name you gave to `--filter`. |
| `snapshot not yet recorded` | There are no saved answers yet. See [`snapshot`](#snapshot-has-anything-changed). |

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

To read more:

- [Your first test](https://github.com/aforsythe/CTL/blob/feature/module-test-table/moduletest/docs/QUICKSTART.md)
- [Everything you can write in a test file](https://github.com/aforsythe/CTL/blob/feature/module-test-table/moduletest/docs/YAML_SCHEMA.md)
- [More about tolerance](https://github.com/aforsythe/CTL/blob/feature/module-test-table/moduletest/docs/TOLERANCE.md)
- [Command-line options](https://github.com/aforsythe/CTL/blob/feature/module-test-table/moduletest/docs/CLI.md)
- [Tests written in CTL](https://github.com/aforsythe/CTL/blob/feature/module-test-table/moduletest/docs/TESTKIT_API.md)

## License

Apache-2.0. See [LICENSE](./LICENSE).
