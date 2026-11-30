/*
 * hbcheck - finding the tests: functions by name, the module they are in,
 * their order in it, and the static Setup() / Teardown() of that module
 *
 * Copyright 2026 Srdjan Dragojlovic
 * License: GPL 2 or later with the Harbour exception (see LICENSE.txt)
 */

#include "hbapi.h"
#include "hbapiitm.h"
#include "hbvm.h"
#include "hbstack.h"

#include <stdlib.h>

/* VM functions that are not in the public headers (in the static Harbour libraries:
   test programs are linked statically, the default of hbmk2) */
extern const char *  hb_vmFindModuleSymbolName( PHB_SYMB pSym );
extern HB_BOOL       hb_vmFindModuleSymbols( PHB_SYMB pSym, PHB_SYMB * pSymbols, HB_USHORT * puiSymbols );

typedef struct
{
   const char * szPre;
   HB_SIZE      nPre;
   PHB_ITEM     pRet;
} HC_FIND;

static HB_BOOL hc_find( PHB_DYNS pDyn, void * cargo )
{
   HC_FIND * f = ( HC_FIND * ) cargo;

   if( hb_dynsymIsFunction( pDyn ) && hb_strnicmp( hb_dynsymName( pDyn ), f->szPre, f->nPre ) == 0 )
   {
      PHB_SYMB pSym = hb_dynsymSymbol( pDyn ), pSyms = NULL;
      HB_USHORT uiCount = 0;
      const char * szModule = hb_vmFindModuleSymbolName( pSym );
      PHB_ITEM pRow = hb_itemArrayNew( 3 );

      hb_arraySetC( pRow, 1, hb_dynsymName( pDyn ) );
      hb_arraySetC( pRow, 2, szModule ? szModule : "" );
      hb_arraySetNI( pRow, 3, hb_vmFindModuleSymbols( pSym, &pSyms, &uiCount ) && pSyms ? ( int ) ( pSym - pSyms ) : 0 );
      hb_arrayAddForward( f->pRet, pRow );
      hb_itemRelease( pRow );
   }
   return HB_TRUE;
}

/* HC_C_TESTS( cPrefix ) --> { { cName, cModule, nOrder }, ... } of the functions whose name
   starts with cPrefix; nOrder: the place of the function in the symbols of its module */
HB_FUNC( HC_C_TESTS )
{
   HC_FIND f;

   f.szPre = hb_parcx( 1 );
   f.nPre = strlen( f.szPre );
   f.pRet = hb_itemArrayNew( 0 );
   hb_dynsymEval( hc_find, &f );
   hb_itemReturnRelease( f.pRet );
}

/* HC_C_LOCAL( cFunction, cName ) --> the function cName (also STATIC) of the module
   in which cFunction is, as a symbol for hb_ExecFromArray(); NIL when there is none */
HB_FUNC( HC_C_LOCAL )
{
   PHB_DYNS pDyn = hb_dynsymFindName( hb_parcx( 1 ) );
   const char * szName = hb_parcx( 2 );

   if( pDyn && hb_dynsymIsFunction( pDyn ) )
   {
      PHB_SYMB pSym = hb_dynsymSymbol( pDyn ), pSyms = NULL;
      HB_USHORT ui, uiCount = 0;

      if( hb_vmFindModuleSymbols( pSym, &pSyms, &uiCount ) && pSyms )
      {
         for( ui = 0; ui < uiCount; ui++ )
         {
            if( ( pSyms[ ui ].scope.value & HB_FS_LOCAL ) && pSyms[ ui ].value.pFunPtr &&
                hb_stricmp( pSyms[ ui ].szName, szName ) == 0 )
            {
               hb_itemPutSymbol( hb_stackReturnItem(), &pSyms[ ui ] );
               return;
            }
         }
      }
   }
   hb_ret();
}

/* HC_C_NUM( n ) --> the shortest text that gives the number back: 0.30000000000000004 */
HB_FUNC( HC_C_NUM )
{
   double d = hb_parnd( 1 );
   char buf[ 64 ];
   int p;

   for( p = 1; p <= 17; p++ )
   {
      hb_snprintf( buf, sizeof( buf ), "%.*g", p, d );
      if( strtod( buf, NULL ) == d )
         break;
   }
   hb_retc( buf );
}
