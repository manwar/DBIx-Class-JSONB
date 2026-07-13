#!/usr/bin/env perl
#
use strict;
use warnings;
use Test::More;

package TestSchema::ResultSet::User;

use base qw/DBIx::Class::ResultSet/;

__PACKAGE__->load_components(qw/ResultSet::JSONB/);

sub jsonb_engine { 'mysql' }

# Global variables to capture arguments passed into update/delete operations
our $CAPTURED_UPDATES = undef;

sub update {
    my ($self, $updates) = @_;
    $CAPTURED_UPDATES = $updates;
    return 1;
}

1;

package TestSchema::Result::User;

use base qw/DBIx::Class::Core/;

__PACKAGE__->load_components(qw/JSONB/);
__PACKAGE__->table('users');
__PACKAGE__->add_columns(
    id        => { data_type => 'integer', is_auto_increment => 1 },
    name      => { data_type => 'varchar', size => 255 },
    meta_data => { data_type => 'jsonb' },
);
__PACKAGE__->set_primary_key('id');
__PACKAGE__->resultset_class('TestSchema::ResultSet::User');

1;

package TestSchema;

use base qw/DBIx::Class::Schema/;

__PACKAGE__->register_class('User', 'TestSchema::Result::User');

1;

package main;

my $schema = TestSchema->connect('dbi:SQLite:dbname=:memory:');
my $rs     = $schema->resultset('User');

subtest 'MySQL - Read Operations (search_json_key)' => sub {
    my $target_rs = $rs->search_json_key('meta_data', 'role', 'admin');

    # DBIC stores literal SQL structures inside the 'where' attribute block
    my $where_clause = $target_rs->{attrs}{where};

    is(ref($where_clause), 'REF', 'Generates a literal scalar reference wrapper');
    my $literal_array = ${$where_clause};

    like($literal_array->[0], qr/json_extract\(meta_data, '\$\.role'\) = \?/, 'Generates valid MySQL json_extract syntax');
    is($literal_array->[1], 'admin', 'Correctly packages bind value');
};

subtest 'MySQL - Read Operations (search_json_contains)' => sub {
    my $target_rs = $rs->search_json_contains('meta_data', { role => 'manager' });

    my $where_clause = $target_rs->{attrs}{where};
    my $literal_array = ${$where_clause};

    like($literal_array->[0], qr/json_extract\(meta_data, '\$\.role'\) = \?/, 'Generates compound json_extract elements for MySQL');
    is($literal_array->[1], 'manager', 'Correctly packages structural parameter');
};

subtest 'MySQL - Update Operations (update_json_key)' => sub {
    $TestSchema::ResultSet::User::CAPTURED_UPDATES = undef;

    $rs->search({ id => 1 })->update_json_key('meta_data', 'status', 'active');
    my $updates = $TestSchema::ResultSet::User::CAPTURED_UPDATES;

    ok($updates, 'Intercepted update payload structure');
    my $where_clause = $updates->{meta_data};

    is(ref($where_clause), 'REF', 'Updates wrapped in double literal scalar reference');
    my $literal_array = ${$where_clause};

    is(ref($literal_array), 'ARRAY', 'Unwrapped internal array structure found');
    like($literal_array->[0], qr/JSON_SET\(meta_data, '\$\.status', \?\)/, 'Generates native MySQL JSON_SET modifier patch');
    is($literal_array->[1], 'active', 'Binds data patch payload safely');
};

subtest 'MySQL - Delete Operations (delete_json_key)' => sub {
    $TestSchema::ResultSet::User::CAPTURED_UPDATES = undef;

    $rs->search({ id => 1 })->delete_json_key('meta_data', 'legacy_key');
    my $updates = $TestSchema::ResultSet::User::CAPTURED_UPDATES;

    ok($updates, 'Intercepted delete payload structure');
    my $where_clause = $updates->{meta_data};

    is(ref($where_clause), 'REF', 'Deletes wrapped in double literal scalar reference');
    my $literal_array = ${$where_clause};

    like($literal_array->[0], qr/JSON_REMOVE\(meta_data, '\$\.legacy_key'\)/, 'Generates native MySQL JSON_REMOVE attribute extraction string');
};

done_testing;
