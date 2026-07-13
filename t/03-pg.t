#!/usr/bin/env perl
#
use strict;
use warnings;
use Test::More;

package TestSchema::ResultSet::User;

use base qw/DBIx::Class::ResultSet/;

__PACKAGE__->load_components(qw/ResultSet::JSONB/);

sub jsonb_engine { 'pg' }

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

subtest 'PostgreSQL - Read Operations (search_json_key)' => sub {
    my $target_rs = $rs->search_json_key('meta_data', 'role', 'admin');
    my $where_clause = $target_rs->{attrs}{where};

    is(ref($where_clause), 'REF', 'Generates a literal scalar reference wrapper');
    my $literal_array = ${$where_clause};

    is(ref($literal_array), 'ARRAY', 'Unwrapped internal array structure found');
    like($literal_array->[0], qr/meta_data->>'role'\s*=\s*\?/, 'Generates native PostgreSQL text extraction syntax (->>)');
    is($literal_array->[1], 'admin', 'Correctly packages bind value');
};

subtest 'PostgreSQL - Read Operations (search_json_contains)' => sub {
    my $target_rs = $rs->search_json_contains('meta_data', { role => 'manager' });
    my $where_clause = $target_rs->{attrs}{where};

    is(ref($where_clause), 'HASH', 'Generates containment hash constraint');

    # Evaluates the internal JSONB containment search operator: {'@>' => '...'}
    my $containment_op = $where_clause->{meta_data};
    is(ref($containment_op), 'HASH', 'Target column uses operator hash');

    ok(exists $containment_op->{'@>'}, 'Employs PostgreSQL containment operator (@>)');
    like($containment_op->{'@>'}, qr/"role":"manager"/, 'Encodes search payload safely as a canonical JSON string');
};

subtest 'PostgreSQL - Update Operations (update_json_key)' => sub {
    $TestSchema::ResultSet::User::CAPTURED_UPDATES = undef;

    $rs->search({ id => 1 })->update_json_key('meta_data', 'status', 'active');
    my $updates = $TestSchema::ResultSet::User::CAPTURED_UPDATES;

    ok($updates, 'Intercepted update payload structure');
    my $where_clause = $updates->{meta_data};

    is(ref($where_clause), 'REF', 'Updates wrapped in double literal scalar reference');
    my $literal_array = ${$where_clause};

    is(ref($literal_array), 'ARRAY', 'Unwrapped internal array structure found');
    like($literal_array->[0], qr/meta_data\s*\|\|\s*\?::jsonb/, 'Generates native PostgreSQL JSONB concatenation patch syntax (||)');
    like($literal_array->[1], qr/"status":"active"/, 'Binds delta update payload safely as encoded JSON string');
};

subtest 'PostgreSQL - Delete Operations (delete_json_key)' => sub {
    $TestSchema::ResultSet::User::CAPTURED_UPDATES = undef;

    $rs->search({ id => 1 })->delete_json_key('meta_data', 'legacy_key');
    my $updates = $TestSchema::ResultSet::User::CAPTURED_UPDATES;

    ok($updates, 'Intercepted delete payload structure');
    my $where_clause = $updates->{meta_data};

    is(ref($where_clause), 'REF', 'Deletes wrapped in double literal scalar reference');
    my $literal_array = ${$where_clause};

    like($literal_array->[0], qr/meta_data\s*-\s*\?/, 'Generates native PostgreSQL JSONB key deletion syntax (-)');
    is($literal_array->[1], 'legacy_key', 'Passes targeting attribute key to the removal bind parameter');
};

done_testing;
