#!/usr/bin/env perl

package Wrapt::Twitch;

use strict;
use warnings;

our $VERSION = "0.1.26";

use WWW::Twitch;

# FIXME: fix Local::Obj::Simple naming, then use it here.
use base qw(Wrapt::Common::Obj);

use fields qw(_api_obj);

use constant WEB_API_ID => 1;
use constant CLI_API_ID => 2;
use constant WWW_TWITCH_API_ID => 3;

sub new {
	my $self = shift();

	my $api_id = shift();
	my $client_id = shift();
	my $client_secret = shift();
	my $user_agent = shift() || "Wrapt-Twitch/${VERSION}";

	# Check API id.
	my $is_api_id_valid = (defined($api_id));

	unless ($is_api_id_valid) {
		warn "Invalid api_id: [${api_id}].";
	}

	# Check cliend id.
	my $is_client_id_valid = (defined($client_id));

	unless ($is_client_id_valid) {
		warn "Invalid client_id: [${client_id}].";
	}

	# Check cliend secret.
	my $is_client_secret_valid = (defined($client_secret));

	unless ($is_client_secret_valid) {
		warn "Invalid client_secret: [${client_secret}].";
	}

	my $are_params_valid = ($is_api_id_valid && $is_client_id_valid && $is_client_secret_valid);

	if ($are_params_valid) {
		my $api_obj = _api_factory($api_id, $client_id, $client_secret, $user_agent);

		my $is_api_obj_valid = (defined($api_obj));

		unless ($is_api_obj_valid) {
			warn "Could not get a valid 'api_obj' from API object factory.";

			return undef;
		}

		$self = $self->SUPER::new(@_);

		$self->_api_obj($api_obj);
	}
	else {
		warn "Invalid parameters, object creation failed.";

		$self = undef;
	}

	return $self;
}

sub _api_factory {
	my $api_obj = undef;

	my $api_id = shift();

	if ($api_id == WEB_API_ID()) {
		use Wrapt::Twitch::Web;

		$api_obj = Wrapt::Twitch::Web->new(@_);
	}
	elsif ($api_id == CLI_API_ID()) {
		use Wrapt::Twitch::CLI;

		$api_obj = Wrapt::Twitch::CLI->new(@_);
	}
	elsif ($api_id == WWW_TWITCH_API_ID()) {
		use Wrapt::Twitch::WWWTwitch;

		$api_obj = Wrapt::Twitch::WWWTwitch->new(@_);
	}
	else {
		warn "Unsupported api_id: [${api_id}].";

		return undef;
	}

	return $api_obj;
}

# Getter/setter for internal users
sub _api_obj {
	my $self = shift();
	my $field = '_api_obj';
	my $value = shift();

	return $self->_field_value($field, $value);
}

# Read-only for external use
sub api_obj {
	my $self = shift();

	return $self->_api_obj();
}

# Check if the channel is live.
# TODO: check if we could do multiple.
sub is_channel_live {
	my $self = shift();
	my $channel_name = shift();

	my $is_channel_live = undef;

	my $is_channel_name_valid = (defined($channel_name) and ($channel_name ne ''));

	unless ($is_channel_name_valid) {
		warn "Got invalid channel name: [${channel_name}].";

		return undef;
	}

	$is_channel_live = $self->api_obj()->is_channel_live($channel_name);

	return $is_channel_live;
}

1;

