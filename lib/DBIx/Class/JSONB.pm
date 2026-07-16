package DBIx::Class::JSONB;

use strict;
use warnings;
use version;

our $VERSION   = qv('v0.0.1');
our $AUTHORITY = 'cpan:MANWAR';

=head1 NAME

DBIx::Class::JSONB - Design-level configuration and automatic inflation for JSONB columns

=head1 VERSION

Version v0.0.1

=cut

use base qw/DBIx::Class::Core/;

__PACKAGE__->load_components(qw/InflateColumn::Serializer/);

=head1 SYNOPSIS

In your C<DBIx::Class> Result (Row) class:

    package MySchema::Result::User;
    use base qw/DBIx::Class::Core/;

    __PACKAGE__->load_components(qw/JSONB/);

    __PACKAGE__->table('users');
    __PACKAGE__->add_columns(
        id        => { data_type => 'integer', is_auto_increment => 1 },
        name      => { data_type => 'varchar', size => 255 },
        meta_data => {
            data_type    => 'jsonb',
            jsonb_engine => 'mysql',
        },
    );
    __PACKAGE__->set_primary_key('id');

=head1 DESCRIPTION

This component sets up automatic serialisation and deserialisation for columns containing
structured JSON data. It extends L<DBIx::Class::InflateColumn::Serializer> to cleanly map raw
database strings to native Perl hash or array references.

Crucially, it injects metadata parameters during column registration (C<register_column>), allowing
you to specify design-level parameters such as the target C<jsonb_engine> straight inside your
column schemas.

=head1 COLUMN ATTRIBUTES

When defining columns via C<add_columns>, the following special parameters are recognised:

=over 4

=item data_type

Setting this to C<'jsonb'> automatically triggers this component's instrumentation logic.

=item is_jsonb

A boolean flag that can be set to C<1> to force JSON serialisation even if your underlying
database column type has an alternative identifier name (e.g., C<text> or C<blob>).

=item jsonb_engine

Specifies the SQL compilation target strategy. Accepts C<'pg'> (PostgreSQL), C<'mysql'>, or
C<'sqlite'>. Defaults to C<'pg'> if left undefined.

=back

=cut

sub register_column {
    my ($self, $column, $info) = @_;

    if ($info->{is_jsonb} || ($info->{data_type} && $info->{data_type} eq 'jsonb')) {
        $info->{serializer_class} ||= 'JSON';

        # We can store design-level configuration in the column info metadata
        $info->{jsonb_engine} ||= 'pg';
    }

    $self->next::method($column, $info);
}

=head1 SEE ALSO

L<DBIx::Class::ResultSet::JSONB>, L<DBIx::Class::InflateColumn::Serializer>, L<JSON::MaybeXS>

=head1 AUTHOR

Mohammad Sajid Anwar, C<< <mohammad.anwar at yahoo.com> >>

=head1 REPOSITORY

L<https://github.com/manwar/DBIx-Class-JSONB>

=head1 BUGS

Please report any bugs or feature requests through the web interface at L<https://github.com/manwar/DBIx-Class-JSONB/issues>.
I will  be notified and then you'll automatically be notified of progress on your bug as I make changes.

=head1 SUPPORT

You can find documentation for this module with the perldoc command.

    perldoc DBIx::Class::JSONB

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

1; # End of DBIx::Class::JSONB
