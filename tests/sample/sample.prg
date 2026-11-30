/* a sample with failures, to see what hbcheck prints:  hbmk2 sample.prg ../../hbcheck.hbm */

PROCEDURE Test_Pass()
   ASSERT Len( "abc" ) IS 3
   RETURN

PROCEDURE Test_Pass2()
   ASSERT Upper( "a" ) $ "ABC"
   RETURN

PROCEDURE Test_Round()
   ASSERT Round( 2.5, 0 ) IS 2
   RETURN

PROCEDURE Test_Nested()
   ASSERT { 1, { "b" } } IS { 1, { "c" } }
   RETURN

PROCEDURE Test_Error()
   LOCAL a := { 1 }
   ? a[ 2 ]
   RETURN

PROCEDURE Test_Float()
   HC_Each( { { 1, 1 }, { 2, 5 }, { 3, 9 } }, {| c | Square( c ) } )
   RETURN

STATIC PROCEDURE Square( c )
   IF c[ 1 ] == 2
      ASSERT 0.1 + 0.2 IS 0.3 MESSAGE "floats"
   ENDIF
   RETURN

PROCEDURE Test_Skipped()
   HC_Skip( "not on this system" )
   RETURN

PROCEDURE Test_Last()
   ASSERT .T.
   RETURN
