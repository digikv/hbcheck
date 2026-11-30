/* hbcheck tests itself: what passes must pass */

STATIC s_aLog := {}

STATIC PROCEDURE Setup()
   AAdd( s_aLog, "setup" )
   RETURN

STATIC PROCEDURE Teardown()
   AAdd( s_aLog, "teardown" )
   RETURN

PROCEDURE Test_Setup_Runs()
   ASSERT ATail( s_aLog ) IS "setup"
   RETURN

PROCEDURE Test_Setup_Teardown_Order()
   /* the previous test was set up and torn down, this one set up */
   ASSERT Len( s_aLog ) >= 3
   ASSERT ATail( s_aLog ) IS "setup"
   ASSERT s_aLog[ Len( s_aLog ) - 1 ] IS "teardown"
   RETURN

PROCEDURE Test_Is()
   ASSERT 1 + 1 IS 2
   ASSERT "abc" IS "abc"
   ASSERT { 1, { "a", .T. }, NIL } IS { 1, { "a", .T. }, NIL }
   ASSERT { "a" => 1, "b" => { 2 } } IS { "b" => { 2 }, "a" => 1 }
   ASSERT 0d20261130 IS hb_SToD( "20261130" )
   ASSERT "abc" IS NOT "abcd"                 /* exact, not SET EXACT OFF */
   ASSERT 1 IS NOT "1"
   ASSERT { 1, 2 } IS NOT { 1, 2, 3 }
   RETURN

PROCEDURE Test_Near()
   ASSERT 0.1 + 0.2 NEAR 0.3
   ASSERT 0.1 + 0.2 IS NOT 0.3
   ASSERT 100 NEAR 101 TOL 0.01
   ASSERT { 1 / 3, 2 / 3 } NEAR { 0.333333333333, 0.666666666667 } TOL 0.000001
   RETURN

PROCEDURE Test_Has()
   ASSERT "Harbour" HAS "bou"
   ASSERT { 1, { 2 }, "x" } HAS { 2 }
   ASSERT { "k" => 1 } HAS "k"
   RETURN

PROCEDURE Test_Error()
   LOCAL a := {}, e

   ASSERT ERROR a[ 5 ] CONTAINS "bound"
   e := hc_AssertError( {|| 1 / "x" }, "1 / x" )
   ASSERT e:subCode IS 1084
   RETURN

PROCEDURE Test_Each()
   HC_Each( { { 1, 1 }, { 2, 4 }, { 3, 9 } }, {| c | hc_AssertIs( c[ 1 ] ^ 2, c[ 2 ], "x^2", "y", NIL, .T. ) } )
   RETURN

PROCEDURE Test_TempDir()
   LOCAL c := HC_TempDir(), c2 := HC_TempDir()

   ASSERT hb_DirExists( c )
   ASSERT !( c == c2 )
   ASSERT hb_MemoWrit( c + "a.txt", "x" )
   ASSERT hb_DirCreate( c + "sub" ) IS 0
   ASSERT hb_MemoWrit( c + "sub" + hb_ps() + "b.txt", "y" )
   s_aLog := { "tmp", c }
   AAdd( s_aLog, "setup" )
   RETURN

PROCEDURE Test_TempDir_Removed()
   ASSERT s_aLog[ 1 ] IS "tmp"
   ASSERT ! hb_DirExists( s_aLog[ 2 ] )
   RETURN

PROCEDURE Test_Skip()
   HC_Skip( "shows the skip" )
   HC_Fail( "never here" )
   RETURN

/* the sample with failures, run as a program: what it prints */
PROCEDURE Test_Sample_Output()
   LOCAL cOut := "", cErr := "", nRet, cExe := "sample" + hb_ps() + "sample" + iif( hb_ps() == "\", ".exe", "" )

   IF ! hb_FileExists( cExe )
      HC_Skip( "build sample first: cd sample && hbmk2 sample.prg ../../hbcheck.hbm" )
   ENDIF
   nRet := hb_processRun( cExe, , @cOut, @cErr )
   ASSERT nRet IS 1
   ASSERT cOut HAS "collected 8 tests in 1 files"
   ASSERT cOut HAS "sample.prg ..FFEFs."
   ASSERT cOut HAS "ASSERT Round( 2.5, 0 ) IS 2"
   ASSERT cOut HAS "got:      3"
   ASSERT cOut HAS "first difference at [2][1]: " + '"b" vs "c"'
   ASSERT cOut HAS "got:      0.30000000000000004"
   ASSERT cOut HAS "Error BASE/1132  Bound error: array access"
   ASSERT cOut HAS "called from TEST_ERROR (sample.prg:"
   ASSERT cOut HAS "case 2 of 3: { 2, 5 }"
   ASSERT cOut HAS "3 failed, 1 error, 3 passed, 1 skipped"
   nRet := hb_processRun( cExe + " -k round -q", , @cOut, @cErr )
   ASSERT cOut HAS "1 failed, 0 passed"
   nRet := hb_processRun( cExe + " -x", , @cOut, @cErr )
   ASSERT cOut HAS "not run (-x)"
   nRet := hb_processRun( cExe + " -q --junit " + HC_TempDir() + "j.xml", , @cOut, @cErr )
   ASSERT nRet IS 1
   RETURN

PROCEDURE Test_JUnit()
   LOCAL c, cDir := HC_TempDir(), cExe := "sample" + hb_ps() + "sample" + iif( hb_ps() == "\", ".exe", "" )

   IF ! hb_FileExists( cExe )
      HC_Skip( "no sample" )
   ENDIF
   hb_processRun( cExe + " -q --junit " + cDir + "j.xml", , @c, @c )
   c := hb_MemoRead( cDir + "j.xml" )
   ASSERT c HAS '<testsuites tests="8" failures="3" errors="1" skipped="1"'
   ASSERT c HAS '<testcase classname="sample" name="TEST_ROUND"'
   ASSERT c HAS "<failure message="
   RETURN
