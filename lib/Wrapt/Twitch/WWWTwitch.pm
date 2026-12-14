#!/usr/bin/env perl

package Wrapt::Twitch::WWWTwitch;

use strict;
use warnings;

# FIXME: fix naming of Common::Obj and use a new one here.
use base qw(Wrapt::Twitch::Abstract);

use WWW::Twitch;

use fields qw(_api_obj);

sub new {
	my $self = shift();
	
	my $api_obj = WWW::Twitch->new();

	my $is_api_obj_valid = (defined($api_obj));

	unless ($is_api_obj_valid) {
		warn "Could not create a valid 'api_obj'.";

		return undef;
	}

	$self = $self->SUPER::new(@_);

	$self->_api_obj($api_obj);

	return $self;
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
		warn "Got invalid channel name: '${channel_name}'.";

		return undef;
	}

	# NOTE: is_live() doesn't work, so let's work it around with live_stream(),
#	$is_channel_live = $self->api_obj()->is_live($channel_name);

	#	NOTE: also, we need to eval {} it because it breaks (if the nickname is non-existent?).
	eval {
		$is_channel_live = defined($self->api_obj()->live_stream($channel_name));
	};

	if ($@) {
		warn "Couldn't get a stream status for channel [${channel_name}], reason: [${@}].";
	}

	return $is_channel_live;
}

1;


