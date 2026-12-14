#!/usr/bin/env perl

package use_api_cli_test;

use strict;
use warnings;

Wrapt::Twitch::CLI::Test->test_use();
Wrapt::Twitch::CLI::Test->test_new();
Wrapt::Twitch::CLI::Test->done();

1;

package Wrapt::Twitch::CLI::Test;

use strict;
use warnings;

use Test::More;

use lib './lib';

use constant MAIN_CLASS => 'Wrapt::Twitch::CLI';

# FIXME: should be similar to IRL ones.
use constant CLIENT_ID => '1234567890';
use constant CLIENT_SECRET => '1234567890';
use constant CLIENT_USERAGENT => 'Wrapt-Twitch-CLI-Test';

sub test_use {
	my $class = MAIN_CLASS();

	use_ok($class);
}

sub test_new {
	my $class = MAIN_CLASS();

	my $client_id = CLIENT_ID();
	my $client_secret = CLIENT_SECRET();

	my $user_agent = CLIENT_USERAGENT();

	new_ok(
		$class => [
			$client_id,
			$client_secret,
			$user_agent
		]
	);
}

sub done {
	done_testing();
}

1;

