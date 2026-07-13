#!/usr/bin/env perl

use strict;
use warnings;
use ExtUtils::MakeMaker;

WriteMakefile(
    NAME               => 'DBIx::Class::JSONB',
    AUTHOR             => 'Mohammad Sajid Anwar <mohammad.anwar@yahoo.com>',
    VERSION_FROM       => 'lib/DBIx/Class/JSONB.pm',
    ABSTRACT_FROM      => 'lib/DBIx/Class/JSONB.pm',
    LICENSE            => 'artistic_2',
    MIN_PERL_VERSION   => '5.010000',
    CONFIGURE_REQUIRES => {
        'ExtUtils::MakeMaker' => '0',
    },
    TEST_REQUIRES => {
        'Test::More'  => '0.98',
        'DBD::SQLite' => '0',
    },
    PREREQ_PM => {
        'DBIx::Class'   => '0.082840',
        'JSON::MaybeXS' => '0',
        'DBIx::Class::InflateColumn::Serializer' => '0',
    },
    dist  => { COMPRESS => 'gzip -9f', SUFFIX => 'gz', },
    clean => { FILES => 'DBIx-Class-JSONB-*' },
    META_MERGE => {
        'meta-spec' => { version => 2 },
        provides    => {
            'DBIx::Class::JSONB' => {
                file    => 'lib/DBIx/Class/JSONB.pm',
                version => MM->parse_version('lib/DBIx/Class/JSONB.pm')
            },
            'DBIx::Class::ResultSet::JSONB' => {
                file    => 'lib/DBIx/Class/ResultSet/JSONB.pm',
                version => MM->parse_version('lib/DBIx/Class/ResultSet/JSONB.pm')
            },
        },
        resources => {
            repository => {
                type => 'git',
                url  => 'https://github.com/manwar/DBIx-Class-JSONB.git',
                web  => 'https://github.com/manwar/DBIx-Class-JSONB',
            },
            bugtracker => {
                web    => 'https://github.com/manwar/DBIx-Class-JSONB/issues'
            },
        },
    },
);
