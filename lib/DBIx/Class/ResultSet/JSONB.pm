package DBIx::Class::ResultSet::JSONB;

use strict;
use warnings;
use version;

our $VERSION   = qv('v0.0.1');
our $AUTHORITY = 'cpan:MANWAR';

=head1 NAME

DBIx::Class::ResultSet::JSONB - Native database-side CRUD operations for JSONB structures

=head1 VERSION

Version v0.0.1

=cut

use base qw/DBIx::Class::ResultSet/;
use JSON::MaybeXS;

my $coder = JSON::MaybeXS->new->utf8->canonical;

=head1 SYNOPSIS

Inside your explicit ResultSet package file:

    package MySchema::ResultSet::User;
    use base qw/DBIx::Class::ResultSet/;

    __PACKAGE__->load_components(qw/ ResultSet::JSONB /);

    # Lock this ResultSet to MySQL dialection rules
    sub jsonb_engine { 'mysql' }

    1;

In your application controllers:

    my $rs = $schema->resultset('User');

    # 1. Look up precise key values natively
    my $admins = $rs->search_json_key('meta_data', 'role', 'admin');

    # 2. Check compound object containment matching
    my $gold_users = $rs->search_json_contains('meta_data', { tier => 'gold', status => 'active' });

    # 3. Modify single fields database-side without inflating the row
    $rs->search({ id => 42 })->update_json_key('meta_data', 'theme', 'sapphire');

    # 4. Remove a key entirely from a document structural tree
    $rs->search({ id => 42 })->delete_json_key('meta_data', 'legacy_config');

=head1 DESCRIPTION

This module introduces safe database-side processing methods for interacting with document column
structures directly within the storage engine. It transparently abstract away syntactic variances between
B<PostgreSQL>, B<MySQL>, and B<SQLite>.

=cut

# Determine engine choice: Check design-level package configuration first, fallback to runtime sniffing
sub _get_jsonb_engine {
    my $self = shift;

    # 1. Look for design-level package configuration method
    if ($self->can('jsonb_engine')) {
        return lc($self->jsonb_engine);
    }

    # 2. Fallback to runtime sniffing based on database connection
    my $driver = lc($self->result_source->schema->storage->sth_helper->{driver_name} || '');

    # Normalise common Postgres driver naming variants
    return 'pg' if $driver =~ /^(pg|postgres|postgresql)$/;
    return $driver;
}

=head1 METHODS

=head2 search_json_key

Filters records down to matches where the target document structural attribute key matches a specific value scalar.

    my $new_rs = $rs->search_json_key($column, $key, $value);

=cut

#
#
# R - READ Operations

sub search_json_key {
    my ($self, $column, $key, $value) = @_;
    my $engine = $self->_get_jsonb_engine;

    if ($engine eq 'mysql' || $engine eq 'sqlite') {
        return $self->search(\[ "json_extract($column, '\$.$key') = ?", $value ]);
    }

    return $self->search(\[ "$column->>'$key' = ?", $value ]);
}

=head2 search_json_contains

Returns records whose JSON structure contains all the key-value structures
listed inside the provided hashref criteria.

    my $new_rs = $rs->search_json_contains($column, \%hashref);

=cut

sub search_json_contains {
    my ($self, $column, $hashref) = @_;
    my $engine = $self->_get_jsonb_engine;

    if ($engine eq 'mysql' || $engine eq 'sqlite') {
        my @conds;
        my @binds;
        while (my ($k, $v) = each %$hashref) {
            push @conds, "json_extract($column, '\$.$k') = ?";
            push @binds, $v;
        }
        my $sql = join(" AND ", @conds);
        return $self->search(\[ $sql, @binds ]);
    }

    return $self->search({ $column => { '@>' => $coder->encode($hashref) } });
}

=head2 update_json_key

Performs a raw, memory-efficient in-place database patch modification
targeting a key inside a JSON layout without triggering ORM record-level
object lifecycles.

    $rs->update_json_key($column, $key, $value);

=cut

#
#
# U - UPDATE Operations

sub update_json_key {
    my ($self, $column, $key, $value) = @_;
    my $engine = $self->_get_jsonb_engine;

    if ($engine eq 'mysql') {
        return $self->update({ $column => \["JSON_SET($column, '\$.$key', ?)", $value] });
    }

    if ($engine eq 'sqlite') {
        return $self->update({ $column => \["json_set($column, '\$.$key', ?)", $value] });
    }

    my $patch = $coder->encode({ $key => $value });
    return $self->update({ $column => \["$column || ?::jsonb", $patch] });
}

=head2 delete_json_key

Removes an attribute structural definition element completely from a target document field layout.

    $rs->delete_json_key($column, $key);

=cut

#
#
# D - DELETE Operations

sub delete_json_key {
    my ($self, $column, $key) = @_;
    my $engine = $self->_get_jsonb_engine;

    if ($engine eq 'mysql') {
        return $self->update({ $column => \["JSON_REMOVE($column, '\$.$key')"] });
    }

    if ($engine eq 'sqlite') {
        return $self->update({ $column => \["json_remove($column, '\$.$key')"] });
    }

    return $self->update({ $column => \["$column - ?", $key] });
}

=head1 WHERE IS THE CREATE METHOD?

This ResultSet component does not provide a custom C<create> helper. Because this
distribution includes the row-level L<DBIx::Class::JSONB> component, creating
records with JSON structures works natively using standard DBIC idioms:

    # Native, clean, and fully supported out of the box:
    $schema->resultset('User')->create({
        name      => 'Mohammad',
        meta_data => {
            role   => 'author',
            status => 'active',
        }
    });

=head1 DESIGN CHOICE VS AUTO-DETECTION

This module determines the syntax execution strategy by prioritising options in the following order:

=over 4

=item 1. Explicit Package Configuration Method

If your ResultSet defines a C<jsonb_engine> method, the component uses that string parameter value directly.
This lets you bypass connection sniff rules during isolated continuous integration setups or unique
proxy layers (e.g., PgBouncer transaction configurations).

    sub jsonb_engine { 'sqlite' }

=item 2. Automatic Connection Sniffing

If no explicit choice is defined, the module evaluates the active storage handler's engine parameters
at runtime to map out cross-dialect definitions.

=back

=head1 SEE ALSO

L<DBIx::Class::JSONB>, L<SQL::Abstract>

=head1 AUTHOR

Mohammad Sajid Anwar, C<< <mohammad.anwar at yahoo.com> >>

=head1 REPOSITORY

L<https://github.com/manwar/DBIx-Class-JSONB>

=head1 BUGS

Please report any bugs or feature requests through the web interface at L<https://github.com/manwar/DBIx-Class-JSONB/issues>.
I will  be notified and then you'll automatically be notified of progress on your bug as I make changes.

=head1 SUPPORT

You can find documentation for this module with the perldoc command.

    perldoc DBIx::Class::ResultSet::JSONB

You can also look for information at:

=over 4

=item * BUG Report

L<https://github.com/manwar/DBIx-Class-JSONB/issues>

=item * CPAN Ratings

L<http://cpanratings.perl.org/d/DBIx-Class-JSONB>

=item * Search MetaCPAN

L<http://metacpan.org/dist/DBIx-Class-JSONB/>

=back

=head1 LICENSE AND COPYRIGHT

Copyright (C) 2026 Mohammad Sajid Anwar.

This program  is  free software; you can redistribute it and / or modify it under
the  terms  of the the Artistic License (2.0). You may obtain  a copy of the full
license at:

L<http://www.perlfoundation.org/artistic_license_2_0>

Any  use,  modification, and distribution of the Standard or Modified Versions is
governed by this Artistic License.By using, modifying or distributing the Package,
you accept this license. Do not use, modify, or distribute the Package, if you do
not accept this license.

If your Modified Version has been derived from a Modified Version made by someone
other than you,you are nevertheless required to ensure that your Modified Version
 complies with the requirements of this license.

This  license  does  not grant you the right to use any trademark,  service mark,
tradename, or logo of the Copyright Holder.

This license includes the non-exclusive, worldwide, free-of-charge patent license
to make,  have made, use,  offer to sell, sell, import and otherwise transfer the
Package with respect to any patent claims licensable by the Copyright Holder that
are  necessarily  infringed  by  the  Package. If you institute patent litigation
(including  a  cross-claim  or  counterclaim) against any party alleging that the
Package constitutes direct or contributory patent infringement,then this Artistic
License to you shall terminate on the date that such litigation is filed.

Disclaimer  of  Warranty:  THE  PACKAGE  IS  PROVIDED BY THE COPYRIGHT HOLDER AND
CONTRIBUTORS  "AS IS'  AND WITHOUT ANY EXPRESS OR IMPLIED WARRANTIES. THE IMPLIED
WARRANTIES    OF   MERCHANTABILITY,   FITNESS   FOR   A   PARTICULAR  PURPOSE, OR
NON-INFRINGEMENT ARE DISCLAIMED TO THE EXTENT PERMITTED BY YOUR LOCAL LAW. UNLESS
REQUIRED BY LAW, NO COPYRIGHT HOLDER OR CONTRIBUTOR WILL BE LIABLE FOR ANY DIRECT,
INDIRECT, INCIDENTAL,  OR CONSEQUENTIAL DAMAGES ARISING IN ANY WAY OUT OF THE USE
OF THE PACKAGE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.

=cut

1; # End of DBIx::Class::ResultSet::JSONB
