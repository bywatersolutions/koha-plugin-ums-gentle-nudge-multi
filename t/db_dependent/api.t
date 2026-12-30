#!/usr/bin/env perl

# Copyright 2026 ByWater Solutions
#
# This file is part of the UMS Gentle Nudge plugin.
#
# The UMS Gentle Nudge plugin is free software: you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation, either version 3 of the License, or
# (at your option) any later version.
#
# The UMS Gentle Nudge plugin is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with The UMS Gentle Nudge plugin; if not, see <https://www.gnu.org/licenses>.

use Modern::Perl;

use Test::More tests => 7;
use Test::Mojo;
use t::lib::TestBuilder;
use t::lib::Mocks;

use Koha::Database;
use Koha::Plugin::Com::ByWaterSolutions::UMSGentleNudge;
use JSON qw( encode_json );
use URI::Escape qw( uri_escape_utf8 );

my $schema   = Koha::Database->new->schema;
my $builder  = t::lib::TestBuilder->new;
my $password = 'thePassword123';

my $plugin = Koha::Plugin::Com::ByWaterSolutions::UMSGentleNudge->new;
my $base   = "/api/v1/contrib/" . $plugin->api_namespace;

t::lib::Mocks::mock_preference( 'RESTBasicAuth', 1 );

my $t = Test::Mojo->new('Koha::REST::V1');

subtest 'list() tests' => sub {

    plan tests => 3;

    $schema->storage->txn_begin;

    my $librarian = $builder->build_object( { class => 'Koha::Patrons', value => { flags => 2**19 } } );
    $librarian->set_password( { password => $password, skip_validation => 1 } );

    my $config = $builder->build_object(
        { class => 'UMS::GentleNudge::Configs', value => { config_type => 'global', enabled => 1 } }
    );

    $t->get_ok( "//" . $librarian->userid . ":$password\@$base/configs?q=" . uri_escape_utf8( encode_json( { config_id => $config->config_id } ) ) )
      ->status_is(200)
      ->json_is( '/0/config_id' => $config->config_id );

    $schema->storage->txn_rollback;
};

subtest 'get() tests' => sub {

    plan tests => 5;

    $schema->storage->txn_begin;

    my $librarian = $builder->build_object( { class => 'Koha::Patrons', value => { flags => 2**19 } } );
    $librarian->set_password( { password => $password, skip_validation => 1 } );

    my $config = $builder->build_object(
        { class => 'UMS::GentleNudge::Configs', value => { config_type => 'global', enabled => 0 } }
    );

    $t->get_ok( "//" . $librarian->userid . ":$password\@$base/config/" . $config->config_id )
      ->status_is(200)
      ->json_is( '/config_id' => $config->config_id );

    # Non-existent
    $t->get_ok( "//" . $librarian->userid . ":$password\@$base/config/999999999" )
      ->status_is(404);

    $schema->storage->txn_rollback;
};

subtest 'add() tests' => sub {

    plan tests => 3;

    $schema->storage->txn_begin;

    my $librarian = $builder->build_object( { class => 'Koha::Patrons', value => { flags => 2**19 } } );
    $librarian->set_password( { password => $password, skip_validation => 1 } );

    # Only one global configuration may exist
    UMS::GentleNudge::Configs->search( { config_type => 'global' } )->delete;

    my $body = {
        config_type       => 'global',
        config_name       => 'Test Config',
        enabled           => 1,
        threshold         => "25",
        day_of_week       => "1",
        fees_newer        => "90",
        fees_older        => "0",
        collections_flag  => 'sort1',
        unique_email      => 'ums@example.com',
        config_debit_type => 'MANUAL',
        require_lost      => "0",
    };

    $t->post_ok( "//" . $librarian->userid . ":$password\@$base/configs" => json => $body )
      ->status_is(200)
      ->json_has('/config_id');

    $schema->storage->txn_rollback;
};

subtest 'No exemption flag tests' => sub {

    plan tests => 8;

    $schema->storage->txn_begin;

    my $librarian = $builder->build_object( { class => 'Koha::Patrons', value => { flags => 2**19 } } );
    $librarian->set_password( { password => $password, skip_validation => 1 } );
    my $url = "//" . $librarian->userid . ":$password\@$base";

    # Only one global configuration may exist
    UMS::GentleNudge::Configs->search( { config_type => 'global' } )->delete;

    # The form sends an empty string for "No exemption"
    my $body = {
        config_type       => 'global',
        config_name       => 'Test Config',
        enabled           => 1,
        threshold         => "25",
        day_of_week       => "1",
        fees_newer        => "90",
        fees_older        => "0",
        collections_flag  => 'sort1',
        exemptions_flag   => '',
        unique_email      => 'ums@example.com',
        config_debit_type => 'MANUAL',
        require_lost      => "0",
    };

    $t->post_ok( "$url/configs" => json => $body )->status_is(200)->json_is( '/exemptions_flag' => undef );

    my $config = UMS::GentleNudge::Configs->search( { config_type => 'global' } )->next;
    is( $config->exemptions_flag, undef, 'Added without an exemption flag' );

    $config->exemptions_flag('sort2')->store;
    $t->put_ok( "$url/config/" . $config->config_id => json => $body )->status_is(200);
    $config->discard_changes;
    is( $config->exemptions_flag, undef,   'Exemption flag removed from an existing configuration' );
    is( $config->threshold + 0,   25,      'Other settings are saved' );

    $schema->storage->txn_rollback;
};

subtest 'preview() tests' => sub {

    plan tests => 13;

    $schema->storage->txn_begin;

    my $build_user = sub {
        my ( $flags, @permissions ) = @_;
        my $patron = $builder->build_object( { class => 'Koha::Patrons', value => { flags => $flags } } );
        $patron->set_password( { password => $password, skip_validation => 1 } );
        $builder->build(
            {
                source => 'UserPermission',
                value  => { borrowernumber => $patron->borrowernumber, module_bit => $_->[0], code => $_->[1] }
            }
        ) for @permissions;
        return "//" . $patron->userid . ":$password\@$base";
    };

    # Staff access, plus plugins and/or borrowers permissions
    my $configure = [ 19, 'configure' ];
    my $view      = [ 4,  'list_borrowers' ];
    my $both      = $build_user->( 4, $configure, $view );

    $plugin->store_data( { global_fine_branch => 'patron' } );
    my $config = $builder->build_object(
        {
            class => 'UMS::GentleNudge::Configs',
            value => {
                config_type      => 'library', enabled         => 0,     config_group  => undef,
                collections_flag => 'sort1',   exemptions_flag => undef, ignore_before => undef,
                sftp_server      => undef,     smtp_server     => undef, unique_email  => undef,
                branch           => $builder->build_object( { class => 'Koha::Libraries' } )->branchcode,
            }
        }
    );
    my $path = "/config/" . $config->config_id . "/preview";

    $t->get_ok("$base$path")->status_is(401);
    $t->get_ok( $build_user->( 4, $configure ) . $path )->status_is( 403, 'Needs permission to view patrons' );
    $t->get_ok( $build_user->( 4, $view ) . $path )->status_is( 403, 'Needs permission to configure plugins' );
    $t->get_ok( $both . $path )
        ->status_is(200)
        ->json_is( '/config_id'           => $config->config_id )
        ->json_is( '/submissions/patrons' => [] )
        ->json_is( '/has_destination'     => Mojo::JSON->false );

    $config->delete;
    $t->get_ok( $both . $path )->status_is(404);

    $schema->storage->txn_rollback;
};

subtest 'delete() tests' => sub {

    plan tests => 4;

    $schema->storage->txn_begin;

    my $librarian = $builder->build_object( { class => 'Koha::Patrons', value => { flags => 2**19 } } );
    $librarian->set_password( { password => $password, skip_validation => 1 } );

    my $config = $builder->build_object(
        { class => 'UMS::GentleNudge::Configs', value => { config_type => 'global', enabled => 0 } }
    );

    $t->delete_ok( "//" . $librarian->userid . ":$password\@$base/config/" . $config->config_id )
      ->status_is(204);

    # Already deleted
    $t->delete_ok( "//" . $librarian->userid . ":$password\@$base/config/" . $config->config_id )
      ->status_is(404);

    $schema->storage->txn_rollback;
};

subtest 'add() duplicate detection tests' => sub {

    plan tests => 3;

    $schema->storage->txn_begin;

    my $librarian = $builder->build_object( { class => 'Koha::Patrons', value => { flags => 2**19 } } );
    $librarian->set_password( { password => $password, skip_validation => 1 } );

    my $library = $builder->build_object( { class => 'Koha::Libraries' } );

    my $config = $builder->build_object(
        {
            class => 'UMS::GentleNudge::Configs',
            value => { config_type => 'library', branch => $library->branchcode, enabled => 1 },
        }
    );

    # Valid apart from the duplicate, so the conflict check is reached
    my $body = {
        config_type       => 'library',
        branch            => $library->branchcode,
        enabled           => 1,
        threshold         => "25",
        day_of_week       => "1",
        fees_newer        => "90",
        fees_older        => "0",
        collections_flag  => 'sort1',
        unique_email      => 'ums@example.com',
        config_debit_type => 'MANUAL',
        require_lost      => "0",
    };

    $t->post_ok( "//" . $librarian->userid . ":$password\@$base/configs" => json => $body )
      ->status_is(409)
      ->json_has('/error');

    $schema->storage->txn_rollback;
};
