/*
 * hbcheck - tests for Harbour, like pytest of Python
 *
 * Copyright 2026 Srdjan Dragojlovic
 * License: GPL 2 or later with the Harbour exception (see LICENSE.txt)
 */

#ifndef HBCHECK_CH_
#define HBCHECK_CH_

/* the last rule is tried first */
#xcommand ASSERT <x> [MESSAGE <m>]                  => hc_Assert( <x>, #<x>, <m> )
#xcommand ASSERT <a> IS <b> [MESSAGE <m>]           => hc_AssertIs( <a>, <b>, #<a>, #<b>, <m>, .T. )
#xcommand ASSERT <a> IS NOT <b> [MESSAGE <m>]       => hc_AssertIs( <a>, <b>, #<a>, #<b>, <m>, .F. )
#xcommand ASSERT <a> NEAR <b> [TOL <t>] [MESSAGE <m>] => hc_AssertNear( <a>, <b>, <t>, #<a>, #<b>, <m> )
#xcommand ASSERT <a> HAS <b> [MESSAGE <m>]          => hc_AssertHas( <a>, <b>, #<a>, #<b>, <m> )
#xcommand ASSERT ERROR <x> [CONTAINS <c>] [MESSAGE <m>] => hc_AssertError( {|| <x> }, #<x>, <c>, <m> )

#endif
