#!/usr/bin/env perl

# FIXME: make a common testing module/lib/class and use it here.

package use_twitch_test;

use strict;
use warnings;

Wrapt::Twitch::Test->test_use();
Wrapt::Twitch::Test->test_new();
Wrapt::Twitch::Test->done();

1;

package Wrapt::Twitch::Test;

use strict;
use warnings;

use Test::More;

use lib './lib';

use constant MAIN_CLASS => 'Wrapt::Twitch';

# FIXME: should be similar to IRL ones.
use constant CLIENT_ID => '1234567890';
use constant CLIENT_SECRET => '1234567890';

sub test_use {
	my $class = MAIN_CLASS();

	use_ok($class) or BAIL_OUT();
}

sub test_new {
	### Web backend
	subtest 'Twitch web API as a backend' => sub {
		my $api_id = Wrapt::Twitch::WEB_API_ID();
		my $api_class = 'Wrapt::Twitch::Web';

		my $client_id = CLIENT_ID();
		my $client_secret = CLIENT_SECRET();

		my $twitch_obj = Wrapt::Twitch->new($api_id, $client_id, $client_secret);

		my $is_api_id_web = ((defined($twitch_obj)) && ($twitch_obj->api_obj()->isa($api_class)));

		ok($is_api_id_web);
	};

	### CLI backend
	subtest 'Twitch official CLI as a backend' => sub {
		my $api_id = Wrapt::Twitch::CLI_API_ID();
		my $api_class = 'Wrapt::Twitch::CLI';

		my $client_id = CLIENT_ID();
		my $client_secret = CLIENT_SECRET();

		my $twitch_obj = Wrapt::Twitch->new($api_id, $client_id, $client_secret);

		my $is_api_id_cli = ((defined($twitch_obj)) && ($twitch_obj->api_obj()->isa($api_class)));

		ok($is_api_id_cli);
	};

	### WWW::Twitch backend
	subtest 'WWW::Twitch as a backend' => sub {
		my $api_id = Wrapt::Twitch::WWW_TWITCH_API_ID();
		my $api_class = 'Wrapt::Twitch::WWWTwitch';

		my $client_id = CLIENT_ID();
		my $client_secret = CLIENT_SECRET();

		my $twitch_obj = Wrapt::Twitch->new($api_id, $client_id, $client_secret);

		my $is_api_id_wwwtwitch = ((defined($twitch_obj)) && ($twitch_obj->api_obj()->isa($api_class)));

		ok($is_api_id_wwwtwitch);
	};

	# FIXME: check for client_id/client_secret errors for valid api_ids.

	### Empty parameters to new(), check for error.
	subtest 'Invalid/unsupported backend' => sub {
		my $class = MAIN_CLASS();

		my $obj = Wrapt::Twitch->new();

		my $is_obj_valid = (defined($obj));

		ok(! $is_obj_valid, "Created object of a class '${class}' is not valid.");
	};
}

sub done {
	done_testing();
}

1;

