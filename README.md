# hbcheck

Tests for [Harbour](https://harbour.github.io/), like pytest of Python: a test is an ordinary
procedure whose name starts with `Test_`; hbcheck finds them all by itself, runs each one in
its own error handler and, when something is wrong, shows the expression, what it got and
what it expected.

```harbour
PROCEDURE Test_Invoice_Total()

   LOCAL o := Invoice():New()

   o:AddLine( "Bread", 2, 1.20 )
   o:AddLine( "Milk", 1, 0.95 )
   ASSERT o:Total() IS 3.35
   ASSERT o:Lines() HAS "Milk"

   RETURN
```

```
hbcheck 1.0, Harbour 3.2.1dev
collected 8 tests in 1 files

sample.prg ..FFEFs.

============================== FAILURES ==============================
______________________ TEST_ROUND (sample.prg) _______________________
   ASSERT Round( 2.5, 0 ) IS 2
   got:      3
   expected: 2
   at sample.prg:12, TEST_ROUND

______________________ TEST_NESTED (sample.prg) ______________________
   ASSERT { 1, { "b" } } IS { 1, { "c" } }
   got:      { 1, { "b" } }
   expected: { 1, { "c" } }
   first difference at [2][1]: "b" vs "c"
   at sample.prg:16, TEST_NESTED

___________________ TEST_ERROR (sample.prg) ERROR ____________________
   Error BASE/1132  Bound error: array access
   arguments: { 1 }, 2
   called from TEST_ERROR (sample.prg:21)

______________________ TEST_FLOAT (sample.prg) _______________________
   ASSERT 0.1 + 0.2 IS 0.3
   got:      0.30000000000000004
   expected: 0.3
   message:  floats
   case 2 of 3: { 2, 5 }
   at sample.prg:30, SQUARE

==== 3 failed, 1 error, 3 passed, 1 skipped, 6 asserts in 0.00 s =====
```

(`tests/sample/sample.prg`, made to fail.)

## Why

Harbour has `HBTEST <x> IS <result>` for its own regression tests, and JUnit-style
frameworks where every test is a method of a class derived from `TestCase`. pytest showed that
tests are written when writing one costs nothing: a plain function, a plain `ASSERT`, no
registration, no class. hbcheck brings that to Harbour.

## Build and use

```
git clone https://github.com/digikv/hbcheck
cd hbcheck && hbmk2 hbcheck.hbp && cd ..

hbmk2 -orun tests\*.prg hbcheck\hbcheck.hbm
run
```

`hbcheck.hbm` links the library, makes `HC_Main()` the start of the program and includes
`hbcheck.ch` in every file, so test files need no `#include` and no `Main()`. The program
returns 0 when every test passed, 1 otherwise, for scripts and CI. Test programs are linked
statically (the default of hbmk2): hbcheck reads the symbol tables of the Harbour VM.

Tested with Harbour 3.2 on Windows (MinGW, MSVC 64-bit) and Linux (gcc 32 / 64-bit).

## Tests

- Every public function whose name starts with `TEST_` (any case), in every linked file.
- They run file by file, in the order they are written.
- A `STATIC PROCEDURE Setup()` / `Teardown()` in the same file runs before / after each test of
  that file (also when the test fails).
- A run-time error ends the test as ERROR, with the error and where it came from; the other
  tests still run.

## ASSERT

| | Passes when |
|---|---|
| `ASSERT <lExpr>` | the expression is `.T.` |
| `ASSERT <a> IS <b>` | same type and value; texts exactly (not `SET EXACT`), arrays and hashes element by element |
| `ASSERT <a> IS NOT <b>` | not the same |
| `ASSERT <a> NEAR <b> [TOL <t>]` | numbers (or arrays of numbers) equal within `t` relative to the size, default 1e-9 |
| `ASSERT <a> HAS <b>` | text contains text, array contains an element, hash contains a key |
| `ASSERT ERROR <expr> [CONTAINS <text>]` | the expression ends with a run-time error (whose description contains text) |

Every form takes `MESSAGE <cText>` at the end. `ASSERT <a> == <b>` works too, but only
`IS` can show both sides: the preprocessor cannot split an expression at `==`.

## Functions

| | |
|---|---|
| `HC_Each( aCases, bBlock )` | the block for every case; a failure tells which case (like `pytest.mark.parametrize`) |
| `HC_Skip( [ cReason ] )` | ends the test as skipped (no library, other system) |
| `HC_Fail( [ cMsg ] )` | ends the test as failed |
| `HC_TempDir()` | a new empty folder for this test, removed with its content after the test |
| `HC_Run( [ aArgs ] )` | runs the tests from your own `Main()`; returns 0 when all passed |

## Options of the test program

| | |
|---|---|
| `-v` | every test with its result and time, and the slowest tests |
| `-q` | only the failures and the summary |
| `-x` | stop at the first failure |
| `-k text` | only the tests whose name or file contains text |
| `--junit file.xml` | the results as JUnit XML, read by CI systems (GitHub Actions, GitLab, Jenkins) |
| `--list` | list the tests without running them |

## hbcheck tests itself

```
cd tests\sample && hbmk2 sample.prg ..\..\hbcheck.hbm && cd ..
hbmk2 -orun test_hbcheck.prg ..\hbcheck.hbm && run -v
```

`test_hbcheck.prg` checks every `ASSERT`, `Setup` / `Teardown`, `HC_Each`, `HC_TempDir`, and
runs the sample above to check what it prints, its exit code, `-k`, `-x` and the JUnit file.

## License

The same license as Harbour: GPL 2 or later, with the Harbour exception, which allows linking
into programs under any license (see `LICENSE.txt`).

## Support

This library is developed in my spare time. If it helps you in your work, a voluntary donation to support further development is warmly appreciated:

- **PayPal:** `digikv@yahoo.com` ([donate](https://www.paypal.com/donate/?business=digikv%40yahoo.com&currency_code=EUR))
