#!/usr/bin/env perl

use 5.006;
use strict;
use warnings FATAL   => 'all';
use Test::More tests => 2;

BEGIN {
    use_ok('DBIx::Class::JSONB')            || print "Bail out!\n";
    use_ok('DBIx::Class::ResultSet::JSONB') || print "Bail out!\n";
}

diag( "Testing DBIx::Class::JSONB $DBIx::Class::JSONB::VERSION, Perl $], $^X" );
