/*
 * hbcheck - tests for Harbour, like pytest of Python
 *
 * Every public function whose name starts with TEST_ is a test. hbcheck finds them,
 * runs each in its own error handler and tells which failed, where and why:
 *
 *    PROCEDURE Test_Round()
 *       ASSERT Round( 2.5, 0 ) IS 3
 *       RETURN
 *
 *    hbmk2 -orun test_*.prg hbcheck.hbm  &&  run [-v] [-x] [-k text] [--junit file.xml]
 *
 * Copyright 2026 Srdjan Dragojlovic
 * License: GPL 2 or later with the Harbour exception (see LICENSE.txt)
 */

#define HC_VERSION   "1.0"
#define HC_FAIL      "HBCHECK-FAIL"
#define HC_SKIP      "HBCHECK-SKIP"
#define HC_ERROR     "HBCHECK-ERROR"

THREAD STATIC t_cCase                  /* label of the case of HC_Each() */
THREAD STATIC t_aTemp                  /* temporary folders of the running test */

STATIC s_nAsserts := 0

/* ---------------------------------------------------------------- runner */

/* entry of a test program: hbmk2 ... hbcheck.hbm (-main=HC_Main) */
PROCEDURE HC_Main( ... )

   ErrorLevel( HC_Run( hb_AParams() ) )

   RETURN

/* runs the tests; aArgs: -v -q -x -k <text> --junit <file> --list; returns 0 = all passed */
FUNCTION HC_Run( aArgs )

   LOCAL lVerbose := .F., lQuiet := .F., lStop := .F., cFilter := "", cJUnit := "", lList := .F.
   LOCAL aTests, aRun := {}, a, r, i, cMod := NIL, nT0 := hb_MilliSeconds(), nPass := 0, nFail := 0, nErr := 0, nSkip := 0
   LOCAL cLine := "", nMods := 0, cSum, aSlow

   aArgs := hb_defaultValue( aArgs, {} )
   FOR i := 1 TO Len( aArgs )
      SWITCH Lower( aArgs[ i ] )
      CASE "-v" ; CASE "--verbose"
         lVerbose := .T.
         EXIT
      CASE "-q" ; CASE "--quiet"
         lQuiet := .T.
         EXIT
      CASE "-x" ; CASE "--exitfirst"
         lStop := .T.
         EXIT
      CASE "-k"
         IF i < Len( aArgs )
            cFilter := Upper( aArgs[ ++i ] )
         ENDIF
         EXIT
      CASE "--junit"
         IF i < Len( aArgs )
            cJUnit := aArgs[ ++i ]
         ENDIF
         EXIT
      CASE "--list"
         lList := .T.
         EXIT
      CASE "-h" ; CASE "--help" ; CASE "/?"
         _HC_Out( "hbcheck " + HC_VERSION + ": runs every function TEST_* of the program" )
         _HC_Out( "  -v          every test with its time" )
         _HC_Out( "  -q          only the failures and the summary" )
         _HC_Out( "  -x          stop at the first failure" )
         _HC_Out( "  -k text     only the tests whose name or file contains text" )
         _HC_Out( "  --junit f   write the results as JUnit XML (for CI)" )
         _HC_Out( "  --list      list the tests, do not run them" )
         RETURN 0
      OTHERWISE
         _HC_Out( "hbcheck: unknown option " + aArgs[ i ] + " (-h for help)" )
         RETURN 2
      ENDSWITCH
   NEXT

   aTests := {}
   FOR EACH a IN HC_C_TESTS( "TEST_" )
      a[ 2 ] := hb_FNameNameExt( a[ 2 ] )
      IF Empty( cFilter ) .OR. cFilter $ Upper( a[ 1 ] ) .OR. cFilter $ Upper( a[ 2 ] )
         AAdd( aTests, a )
      ENDIF
   NEXT
   ASort( aTests,,, {| x, y | iif( x[ 2 ] == y[ 2 ], x[ 3 ] < y[ 3 ], x[ 2 ] < y[ 2 ] ) } )
   AEval( aTests, {| x, n | iif( n == 1 .OR. !( x[ 2 ] == aTests[ n - 1 ][ 2 ] ), nMods++, NIL ) } )

   IF lList
      FOR EACH a IN aTests
         _HC_Out( a[ 2 ] + "::" + a[ 1 ] )
      NEXT
      _HC_Out( hb_ntos( Len( aTests ) ) + " tests" )
      RETURN 0
   ENDIF

   IF ! lQuiet
      _HC_Out( "hbcheck " + HC_VERSION + ", Harbour " + hb_Version( 0 ) )
      _HC_Out( "collected " + hb_ntos( Len( aTests ) ) + " tests in " + hb_ntos( nMods ) + " files" )
      _HC_Out( "" )
   ENDIF

   s_nAsserts := 0
   FOR EACH a IN aTests
      IF ! lQuiet .AND. ! lVerbose .AND. !( a[ 2 ] == cMod )
         IF cMod != NIL
            _HC_Out( cLine )
         ENDIF
         cMod := a[ 2 ]
         cLine := a[ 2 ] + " "
      ENDIF
      r := _HC_RunOne( a[ 1 ] )
      AAdd( aRun, { a[ 1 ], a[ 2 ], r[ 1 ], r[ 2 ], r[ 3 ] } )
      SWITCH r[ 1 ]
      CASE "passed" ; nPass++ ; EXIT
      CASE "failed" ; nFail++ ; EXIT
      CASE "error"  ; nErr++  ; EXIT
      CASE "skipped" ; nSkip++ ; EXIT
      ENDSWITCH
      IF lVerbose
         _HC_Out( a[ 2 ] + "::" + a[ 1 ] + " " + Upper( r[ 1 ] ) + ;
                  iif( r[ 1 ] == "skipped" .AND. ! Empty( r[ 2 ] ), " (" + r[ 2 ] + ")", "" ) + ;
                  " (" + hb_ntos( r[ 3 ] ) + " ms)" )
      ELSEIF ! lQuiet
         cLine += { "passed" => ".", "failed" => "F", "error" => "E", "skipped" => "s" }[ r[ 1 ] ]
      ENDIF
      IF lStop .AND. ( r[ 1 ] == "failed" .OR. r[ 1 ] == "error" )
         EXIT
      ENDIF
   NEXT
   IF ! lQuiet .AND. ! lVerbose .AND. cMod != NIL
      _HC_Out( cLine )
   ENDIF

   IF nFail + nErr > 0
      _HC_Out( "" )
      _HC_Out( _HC_Title( "FAILURES", "=" ) )
      FOR EACH a IN aRun
         IF a[ 3 ] == "failed" .OR. a[ 3 ] == "error"
            _HC_Out( _HC_Title( a[ 1 ] + " (" + a[ 2 ] + ")" + iif( a[ 3 ] == "error", " ERROR", "" ), "_" ) )
            _HC_Out( a[ 4 ] )
            _HC_Out( "" )
         ENDIF
      NEXT
   ENDIF

   IF lVerbose
      aSlow := ASort( AClone( aRun ),,, {| x, y | x[ 5 ] > y[ 5 ] } )
      IF ! Empty( aSlow ) .AND. aSlow[ 1 ][ 5 ] >= 100
         _HC_Out( "" )
         _HC_Out( "slowest:" )
         FOR i := 1 TO Min( 5, Len( aSlow ) )
            IF aSlow[ i ][ 5 ] >= 100
               _HC_Out( "  " + Str( aSlow[ i ][ 5 ] / 1000, 7, 2 ) + " s  " + aSlow[ i ][ 2 ] + "::" + aSlow[ i ][ 1 ] )
            ENDIF
         NEXT
      ENDIF
   ENDIF

   cSum := ""
   IF nFail > 0
      cSum += hb_ntos( nFail ) + " failed, "
   ENDIF
   IF nErr > 0
      cSum += hb_ntos( nErr ) + iif( nErr == 1, " error, ", " errors, " )
   ENDIF
   cSum += hb_ntos( nPass ) + " passed"
   IF nSkip > 0
      cSum += ", " + hb_ntos( nSkip ) + " skipped"
   ENDIF
   IF Len( aRun ) < Len( aTests )
      cSum += ", " + hb_ntos( Len( aTests ) - Len( aRun ) ) + " not run (-x)"
   ENDIF
   cSum += ", " + hb_ntos( s_nAsserts ) + " asserts in " + _HC_Sec( hb_MilliSeconds() - nT0 )
   _HC_Out( _HC_Title( cSum, "=" ) )

   IF ! Empty( cJUnit )
      _HC_JUnit( cJUnit, aRun, hb_MilliSeconds() - nT0 )
   ENDIF

   RETURN iif( nFail + nErr > 0 .OR. Empty( aTests ), 1, 0 )

/* { cStatus, cText, nMs } of one test */
STATIC FUNCTION _HC_RunOne( cName )

   LOCAL bOld, xR, nT := hb_MilliSeconds(), aRes := { "passed", "", 0 }, sSetup, sTear, aT

   t_cCase := NIL
   t_aTemp := {}
   sSetup := HC_C_LOCAL( cName, "SETUP" )
   sTear := HC_C_LOCAL( cName, "TEARDOWN" )

   bOld := ErrorBlock( {| e | Break( { HC_ERROR, e, _HC_Stack() } ) } )
   BEGIN SEQUENCE
      IF sSetup != NIL
         hb_ExecFromArray( { sSetup } )
      ENDIF
      hb_ExecFromArray( cName )
   RECOVER USING xR
      aRes := _HC_Result( xR )
   END SEQUENCE
   IF sTear != NIL
      BEGIN SEQUENCE
         hb_ExecFromArray( { sTear } )
      RECOVER USING xR
         IF aRes[ 1 ] == "passed" .OR. aRes[ 1 ] == "skipped"
            aRes := _HC_Result( xR )
            aRes[ 1 ] := "error"
            aRes[ 2 ] := "in Teardown(): " + aRes[ 2 ]
         ENDIF
      END SEQUENCE
   ENDIF
   ErrorBlock( bOld )

   FOR EACH aT IN t_aTemp
      _HC_RmTree( aT )
   NEXT
   t_aTemp := {}
   aRes[ 3 ] := hb_MilliSeconds() - nT

   RETURN aRes

STATIC FUNCTION _HC_Result( xR )

   LOCAL e, c, x

   IF HB_ISARRAY( xR ) .AND. Len( xR ) >= 2 .AND. HB_ISSTRING( xR[ 1 ] )
      SWITCH xR[ 1 ]
      CASE HC_FAIL
         RETURN { "failed", xR[ 2 ], 0 }
      CASE HC_SKIP
         RETURN { "skipped", xR[ 2 ], 0 }
      CASE HC_ERROR
         e := xR[ 2 ]
         c := "   Error " + e:subSystem + "/" + hb_ntos( e:subCode ) + "  " + e:description
         IF ! Empty( e:operation )
            c += ": " + e:operation
         ENDIF
         IF HB_ISARRAY( e:args ) .AND. ! Empty( e:args )
            c += hb_eol() + "   arguments:"
            FOR EACH x IN e:args
               c += " " + _HC_Show( x ) + iif( x:__enumIsLast(), "", "," )
            NEXT
         ENDIF
         IF ! Empty( e:osCode )
            c += hb_eol() + "   OS error " + hb_ntos( e:osCode )
         ENDIF
         RETURN { "error", c + hb_eol() + xR[ 3 ], 0 }
      ENDSWITCH
   ENDIF

   RETURN { "error", "   BREAK with " + _HC_Show( xR ), 0 }

/* where the run-time error came from, up to the runner */
STATIC FUNCTION _HC_Stack()

   LOCAL c := "", n := 2, cP

   DO WHILE ! Empty( cP := ProcName( n ) )
      IF cP == "_HC_RUNONE" .OR. cP == "HB_EXECFROMARRAY"
         EXIT
      ENDIF
      IF !( Left( cP, 3 ) == "(b)" ) .AND. !( cP == "BREAK" )
         c += iif( Empty( c ), "", hb_eol() ) + "   called from " + cP + ;
              iif( Empty( ProcFile( n ) ), "", " (" + hb_FNameNameExt( ProcFile( n ) ) + ":" + hb_ntos( ProcLine( n ) ) + ")" )
      ENDIF
      n++
   ENDDO

   RETURN c

/* ---------------------------------------------------------------- asserts */

FUNCTION hc_Assert( lOk, cExpr, cMsg )

   s_nAsserts++
   IF ! HB_ISLOGICAL( lOk )
      _HC_Fail( "ASSERT " + cExpr, "   the value is not logical: " + _HC_Show( lOk ), cMsg )
   ELSEIF ! lOk
      _HC_Fail( "ASSERT " + cExpr, NIL, cMsg )
   ENDIF

   RETURN NIL

/* lSame .T.: a is b (exact: type, text, arrays and hashes element by element); .F.: is not */
FUNCTION hc_AssertIs( a, b, cA, cB, cMsg, lSame )

   LOCAL cDiff := ""

   s_nAsserts++
   IF lSame .AND. ! _HC_Same( a, b, "", @cDiff )
      _HC_Fail( "ASSERT " + cA + " IS " + cB, ;
                "   got:      " + _HC_Show( a ) + hb_eol() + ;
                "   expected: " + _HC_Show( b ) + iif( Empty( cDiff ), "", hb_eol() + "   " + cDiff ), cMsg )
   ELSEIF ! lSame .AND. _HC_Same( a, b, "", @cDiff )
      _HC_Fail( "ASSERT " + cA + " IS NOT " + cB, "   both are: " + _HC_Show( a ), cMsg )
   ENDIF

   RETURN NIL

/* numbers (or arrays of numbers) equal within nTol, relative to the size: default 1e-9 */
FUNCTION hc_AssertNear( a, b, nTol, cA, cB, cMsg )

   LOCAL cDiff := ""

   s_nAsserts++
   nTol := hb_defaultValue( nTol, 0.000000001 )
   IF ! _HC_Near( a, b, nTol, "", @cDiff )
      _HC_Fail( "ASSERT " + cA + " NEAR " + cB, ;
                "   got:      " + _HC_Show( a ) + hb_eol() + ;
                "   expected: " + _HC_Show( b ) + " (tolerance " + _HC_Show( nTol ) + ")" + ;
                iif( Empty( cDiff ), "", hb_eol() + "   " + cDiff ), cMsg )
   ENDIF

   RETURN NIL

/* text contains text, array contains an element, hash contains a key */
FUNCTION hc_AssertHas( a, b, cA, cB, cMsg )

   LOCAL lOk := .F., x, cDiff

   s_nAsserts++
   DO CASE
   CASE HB_ISSTRING( a ) .AND. HB_ISSTRING( b )
      lOk := b $ a
   CASE HB_ISARRAY( a )
      FOR EACH x IN a
         cDiff := ""
         IF _HC_Same( x, b, "", @cDiff )
            lOk := .T.
            EXIT
         ENDIF
      NEXT
   CASE HB_ISHASH( a )
      lOk := hb_HHasKey( a, b )
   ENDCASE
   IF ! lOk
      _HC_Fail( "ASSERT " + cA + " HAS " + cB, ;
                "   " + _HC_Show( a ) + hb_eol() + "   does not have " + _HC_Show( b ), cMsg )
   ENDIF

   RETURN NIL

/* the block must end with a run-time error (whose description contains cText) */
FUNCTION hc_AssertError( bBlock, cExpr, cText, cMsg )

   LOCAL bOld := ErrorBlock( {| e | Break( e ) } ), oErr := NIL, xR

   s_nAsserts++
   BEGIN SEQUENCE
      Eval( bBlock )
   RECOVER USING xR
      oErr := xR
   END SEQUENCE
   ErrorBlock( bOld )

   IF oErr == NIL
      _HC_Fail( "ASSERT ERROR " + cExpr, "   no error happened", cMsg )
   ELSEIF ! HB_ISOBJECT( oErr )
      Break( oErr )                         /* a failed ASSERT inside, or BREAK of the code */
   ELSEIF HB_ISSTRING( cText ) .AND. !( Upper( cText ) $ Upper( oErr:description + " " + oErr:operation ) )
      _HC_Fail( "ASSERT ERROR " + cExpr + " CONTAINS " + _HC_Show( cText ), ;
                "   the error was: " + oErr:subSystem + "/" + hb_ntos( oErr:subCode ) + " " + oErr:description + ;
                iif( Empty( oErr:operation ), "", ": " + oErr:operation ), cMsg )
   ENDIF

   RETURN oErr

/* ---------------------------------------------------------------- helpers for tests */

/* ends the test as failed */
PROCEDURE HC_Fail( cMsg )

   _HC_Fail( hb_defaultValue( cMsg, "HC_Fail()" ), NIL, NIL )

   RETURN

/* ends the test as skipped: IF ! hb_IsFunction( "HPDF_NEW" ); HC_Skip( "no hbhpdf" ); ENDIF */
PROCEDURE HC_Skip( cReason )

   Break( { HC_SKIP, hb_defaultValue( cReason, "" ) } )   /* does not come back */

/* the block once for every case: HC_Each( { { 1, 1 }, { 4, 2 } }, {| a | ... } );
   a failure tells which case */
PROCEDURE HC_Each( aCases, bBlock )

   LOCAL x, c

   FOR EACH x IN aCases
      c := _HC_Show( x )
      t_cCase := "case " + hb_ntos( x:__enumIndex() ) + " of " + hb_ntos( Len( aCases ) ) + ": " + iif( Len( c ) > 60, Left( c, 57 ) + "...", c )
      Eval( bBlock, x, x:__enumIndex() )
   NEXT
   t_cCase := NIL

   RETURN

/* a new empty folder for this test, removed after it (with a separator at the end) */
FUNCTION HC_TempDir()

   LOCAL cDir, n := 0

   IF t_aTemp == NIL
      t_aTemp := {}
   ENDIF
   DO WHILE .T.
      cDir := hb_DirSepAdd( hb_DirTemp() ) + "hbcheck_" + hb_ntos( hb_MilliSeconds() % 100000000 ) + "_" + hb_ntos( ++n )
      IF ! hb_DirExists( cDir ) .AND. hb_DirCreate( cDir ) == 0
         EXIT
      ENDIF
      IF n > 100
         HC_Fail( "HC_TempDir(): cannot create a folder in " + hb_DirTemp() )
      ENDIF
   ENDDO
   AAdd( t_aTemp, cDir )

   RETURN hb_DirSepAdd( cDir )

/* how many ASSERTs ran (in this program) */
FUNCTION HC_Asserts()
   RETURN s_nAsserts

/* ---------------------------------------------------------------- internals */

STATIC PROCEDURE _HC_Fail( cWhat, cDetail, cMsg )

   LOCAL c := "   " + cWhat

   IF cDetail != NIL
      c += hb_eol() + cDetail
   ENDIF
   IF HB_ISSTRING( cMsg ) .AND. ! Empty( cMsg )
      c += hb_eol() + "   message:  " + cMsg
   ENDIF
   IF t_cCase != NIL
      c += hb_eol() + "   " + t_cCase
   ENDIF
   c += hb_eol() + "   at " + hb_FNameNameExt( ProcFile( 2 ) ) + ":" + hb_ntos( ProcLine( 2 ) ) + ", " + ProcName( 2 )
   Break( { HC_FAIL, c } )                   /* does not come back */

STATIC FUNCTION _HC_Same( a, b, cPath, cDiff )

   LOCAL i, k

   IF !( ValType( a ) == ValType( b ) )
      IF ! Empty( cPath )
         cDiff := "first difference at " + cPath + ": " + _HC_Show( a ) + " vs " + _HC_Show( b )
      ELSE
         cDiff := "types differ: " + ValType( a ) + " vs " + ValType( b )
      ENDIF
      RETURN .F.
   ENDIF
   DO CASE
   CASE HB_ISARRAY( a )
      FOR i := 1 TO Min( Len( a ), Len( b ) )
         IF ! _HC_Same( a[ i ], b[ i ], cPath + "[" + hb_ntos( i ) + "]", @cDiff )
            RETURN .F.
         ENDIF
      NEXT
      IF Len( a ) != Len( b )
         cDiff := iif( Empty( cPath ), "", cPath + ": " ) + "length " + hb_ntos( Len( a ) ) + " vs " + hb_ntos( Len( b ) )
         RETURN .F.
      ENDIF
      RETURN .T.
   CASE HB_ISHASH( a )
      FOR EACH k IN hb_HKeys( b )
         IF ! hb_HHasKey( a, k )
            cDiff := iif( Empty( cPath ), "", cPath + ": " ) + "key " + _HC_Show( k ) + " is missing"
            RETURN .F.
         ENDIF
      NEXT
      FOR EACH k IN hb_HKeys( a )
         IF ! hb_HHasKey( b, k )
            cDiff := iif( Empty( cPath ), "", cPath + ": " ) + "key " + _HC_Show( k ) + " is extra"
            RETURN .F.
         ENDIF
         IF ! _HC_Same( a[ k ], b[ k ], cPath + "[" + _HC_Show( k ) + "]", @cDiff )
            RETURN .F.
         ENDIF
      NEXT
      RETURN .T.
   CASE HB_ISSTRING( a )
      IF !( a == b )
         IF ! Empty( cPath )
            cDiff := "first difference at " + cPath + ": " + _HC_Show( a ) + " vs " + _HC_Show( b )
         ELSE
            FOR i := 1 TO Min( Len( a ), Len( b ) )
               IF !( SubStr( a, i, 1 ) == SubStr( b, i, 1 ) )
                  EXIT
               ENDIF
            NEXT
            cDiff := "texts differ from character " + hb_ntos( i ) + iif( Len( a ) != Len( b ), ", lengths " + hb_ntos( Len( a ) ) + " vs " + hb_ntos( Len( b ) ), "" )
         ENDIF
         RETURN .F.
      ENDIF
      RETURN .T.
   CASE a == NIL
      RETURN .T.
   ENDCASE
   IF !( a == b )
      IF ! Empty( cPath )
         cDiff := "first difference at " + cPath + ": " + _HC_Show( a ) + " vs " + _HC_Show( b )
      ENDIF
      RETURN .F.
   ENDIF

   RETURN .T.

STATIC FUNCTION _HC_Near( a, b, nTol, cPath, cDiff )

   LOCAL i

   IF HB_ISNUMERIC( a ) .AND. HB_ISNUMERIC( b )
      IF Abs( a - b ) <= nTol * Max( 1, Abs( b ) )
         RETURN .T.
      ENDIF
      IF ! Empty( cPath )
         cDiff := "first difference at " + cPath + ": " + _HC_Show( a ) + " vs " + _HC_Show( b )
      ENDIF
      RETURN .F.
   ENDIF
   IF HB_ISARRAY( a ) .AND. HB_ISARRAY( b )
      IF Len( a ) != Len( b )
         cDiff := iif( Empty( cPath ), "", cPath + ": " ) + "length " + hb_ntos( Len( a ) ) + " vs " + hb_ntos( Len( b ) )
         RETURN .F.
      ENDIF
      FOR i := 1 TO Len( a )
         IF ! _HC_Near( a[ i ], b[ i ], nTol, cPath + "[" + hb_ntos( i ) + "]", @cDiff )
            RETURN .F.
         ENDIF
      NEXT
      RETURN .T.
   ENDIF

   RETURN _HC_Same( a, b, cPath, @cDiff )

/* a value as source code, numbers with all their digits */
STATIC FUNCTION _HC_Show( x )

   LOCAL c, i

   DO CASE
   CASE HB_ISNUMERIC( x )
      c := _HC_Num( x )
   CASE HB_ISARRAY( x )
      c := "{"
      FOR i := 1 TO Len( x )
         c += iif( i > 1, ", ", " " ) + _HC_Show( x[ i ] )
         IF Len( c ) > 300
            c += ", ..."
            EXIT
         ENDIF
      NEXT
      c += iif( Empty( x ), "}", " }" )
   CASE HB_ISHASH( x )
      c := "{"
      FOR EACH i IN hb_HKeys( x )
         c += iif( i:__enumIndex() > 1, ", ", " " ) + _HC_Show( i ) + " => " + _HC_Show( x[ i ] )
         IF Len( c ) > 300
            c += ", ..."
            EXIT
         ENDIF
      NEXT
      c += iif( Empty( x ), "=>}", " }" )
   CASE HB_ISOBJECT( x )
      c := "object of " + x:ClassName()
   CASE HB_ISBLOCK( x )
      c := "{|| ... }"
   OTHERWISE
      c := hb_ValToExp( x )
   ENDCASE
   IF Len( c ) > 400
      c := Left( c, 397 ) + "..."
   ENDIF

   RETURN c

/* the shortest decimals that give the number back: 0.30000000000000004 */
STATIC FUNCTION _HC_Num( n )

   IF n == Int( n ) .AND. Abs( n ) < 1000000000000000
      RETURN hb_ntos( Int( n ) )
   ENDIF

   RETURN HC_C_NUM( n )

STATIC FUNCTION _HC_Title( c, cCh )

   LOCAL n := Max( 0, 70 - Len( c ) - 2 )

   RETURN Replicate( cCh, Int( n / 2 ) ) + " " + c + " " + Replicate( cCh, n - Int( n / 2 ) )

STATIC FUNCTION _HC_Sec( nMs )
   RETURN LTrim( Str( nMs / 1000, 10, 2 ) ) + " s"

STATIC PROCEDURE _HC_Out( c )

   OutStd( c + hb_eol() )

   RETURN

STATIC PROCEDURE _HC_RmTree( cDir )

   LOCAL a

   cDir := hb_DirSepAdd( cDir )
   FOR EACH a IN Directory( cDir + hb_osFileMask(), "HSD" )
      IF a[ 1 ] == "." .OR. a[ 1 ] == ".."
         LOOP
      ENDIF
      IF "D" $ a[ 5 ]
         _HC_RmTree( cDir + a[ 1 ] )
      ELSE
         FErase( cDir + a[ 1 ] )
      ENDIF
   NEXT
   hb_DirDelete( hb_DirSepDel( cDir ) )

   RETURN

STATIC PROCEDURE _HC_JUnit( cFile, aRun, nMs )

   LOCAL c, a, n := { 0, 0, 0 }

   FOR EACH a IN aRun
      SWITCH a[ 3 ]
      CASE "failed" ; n[ 1 ]++ ; EXIT
      CASE "error" ; n[ 2 ]++ ; EXIT
      CASE "skipped" ; n[ 3 ]++ ; EXIT
      ENDSWITCH
   NEXT
   c := '<?xml version="1.0" encoding="UTF-8"?>' + hb_eol() + ;
        '<testsuites tests="' + hb_ntos( Len( aRun ) ) + '" failures="' + hb_ntos( n[ 1 ] ) + '" errors="' + hb_ntos( n[ 2 ] ) + ;
        '" skipped="' + hb_ntos( n[ 3 ] ) + '" time="' + _HC_XSec( nMs ) + '">' + hb_eol() + ;
        '  <testsuite name="hbcheck" tests="' + hb_ntos( Len( aRun ) ) + '" failures="' + hb_ntos( n[ 1 ] ) + '" errors="' + hb_ntos( n[ 2 ] ) + ;
        '" skipped="' + hb_ntos( n[ 3 ] ) + '" time="' + _HC_XSec( nMs ) + '">' + hb_eol()
   FOR EACH a IN aRun
      c += '    <testcase classname="' + _HC_Xml( hb_FNameName( a[ 2 ] ) ) + '" name="' + _HC_Xml( a[ 1 ] ) + '" time="' + _HC_XSec( a[ 5 ] ) + '"'
      SWITCH a[ 3 ]
      CASE "passed"
         c += '/>' + hb_eol()
         EXIT
      CASE "skipped"
         c += '><skipped message="' + _HC_Xml( a[ 4 ] ) + '"/></testcase>' + hb_eol()
         EXIT
      OTHERWISE
         c += '><' + iif( a[ 3 ] == "failed", "failure", "error" ) + ' message="' + _HC_Xml( AllTrim( MemoLine( a[ 4 ], 200, 1 ) ) ) + '">' + ;
              _HC_Xml( a[ 4 ] ) + '</' + iif( a[ 3 ] == "failed", "failure", "error" ) + '></testcase>' + hb_eol()
      ENDSWITCH
   NEXT
   c += '  </testsuite>' + hb_eol() + '</testsuites>' + hb_eol()
   hb_MemoWrit( cFile, c )

   RETURN

STATIC FUNCTION _HC_XSec( nMs )
   RETURN LTrim( Str( nMs / 1000, 10, 3 ) )

STATIC FUNCTION _HC_Xml( c )
   RETURN StrTran( StrTran( StrTran( StrTran( c, "&", "&amp;" ), "<", "&lt;" ), ">", "&gt;" ), '"', "&quot;" )
