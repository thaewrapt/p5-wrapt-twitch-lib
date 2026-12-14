#!/usr/bin/env perl

package Wrapt::Twitch::Abstract;

use strict;
use warnings;

use base qw(Wrapt::Common::Obj);

use fields qw(_client_secret _client_id _auth_token _user_agent);

our $is_debugged = 0;

# FIXME: introduce subs to return those, so they could be imported into a namespace
# or (alternatively) research how to export them correctly.
use constant TOKEN_ACTION_CREATE 		=> 1;
use constant TOKEN_ACTION_REVOKE 		=> 2;
use constant TOKEN_ACTION_VALIDATE 	=> 3;

sub new {
	my $self = shift();

	# FIXME: add an abstract_constructor method to the super class.
	if ($self eq 'Wrapt::Twitch::Abstract') {
		die("Tried to create an instance of the abstract class.");
	}

	my $client_id = shift();
	my $client_secret = shift();
	my $user_agent = shift();

	# Check client id.
	my $is_client_id_valid = (defined($client_id));

	unless ($is_client_id_valid) {
		warn "Invalid client_id: [${client_id}].";
	}

	# Check client secret.
	my $is_client_secret_valid = (defined($client_secret));

	unless ($is_client_secret_valid) {
		warn "Invalid client_secret: [${client_secret}].";
	}

	# Check user agent.
	my $is_user_agent_valid = (defined($user_agent));

	unless ($is_user_agent_valid) {
		warn "Invalid user_agent: [${user_agent}].";
	}

	my $are_params_valid = ($is_client_id_valid && $is_client_secret_valid && $is_user_agent_valid);

	if ($are_params_valid) {
		$self = $self->SUPER::new(@_);

		$self->_client_id($client_id);
		$self->_client_secret($client_secret);
		$self->_user_agent($user_agent);
	}
	else {
		warn "Invalid parameter(s), object creation failed.";
	}

	return $self;
}

# Check if the channel is live.
sub is_channel_live {
	my $self = shift();

	$self->_abstract_method();
}

# Get current token (may be expired or non-existent).
sub get_current_token {
	my $self = shift();

	$self->_abstract_method();
}

# Get working token (either a working current token, or a renewed non-working token, or a new one).
# NOTE: a workflow should be the same for all implementations.
sub get_working_token {
	my $self = shift();

	my $auth_token = undef;

	my $current_token = $self->get_current_token();

	my $is_token_valid = defined($current_token);

	if ($is_token_valid) {
		my $is_token_working = $self->validate_token($current_token);

		if ($is_token_working) {
			$auth_token = $current_token;
		}
		else {
			warn "Current token [${current_token}] is not valid.";
		}
	}
	else {
# FIXME: this is a debug/warn message, not the error one.
#		warn "No current token found.";
	}

	unless ($auth_token) {
		# Still no luck? Let's try to issue a new one.
		my $new_token = $self->create_token();

		my $is_new_token_valid = defined($new_token) && ($new_token ne '');

		if ($is_new_token_valid) {
			# FIXME: debug
#			warn "Created a new token: [${new_token}].";

			$auth_token = $new_token;
		}
		else {
			warn "Couldn't create a new token.";
		}
	}

	return $auth_token;
}

# Create a new token.
sub create_token {
	my $self = shift();

	my $client_id = $self->_client_id();
	my $client_secret = $self->_client_secret();

	my $auth_token = undef;

	my $is_client_id_valid = (defined($client_id));

	unless ($is_client_id_valid) {
		warn "Invalid client ID: [${client_id}].";
	}

	my $is_client_secret_valid = (defined($client_secret));

	unless ($is_client_secret_valid) {
		warn "Invalid client secret: [${client_secret}].";
	}

	my $are_client_params_valid = ($is_client_id_valid && $is_client_secret_valid);

	if ($are_client_params_valid) {
		# FIXME: introduce subs to return those or alternatively export it correctly
		# to have it in our namespace.
		my $api_action = $self->TOKEN_ACTION_CREATE();

		my $api_response = $self->_token_helper($client_id, $client_secret, $api_action, $auth_token);

		my $is_api_response_valid = $self->_is_api_response_valid($api_response);

		if ($is_api_response_valid) {
			$auth_token = $api_response->{'parsed_response'}->{'access_token'};
		}
		else {
			warn "Invalid API response.";

			$self->_dump(
				'API response dump',
				$api_response
			);
		}
	}
	else {
		# FIXME: do we need it?
		warn "Invalid or missing client credentials.";
	}

	return $auth_token;
}


# Validate existing token.
sub validate_token {
	my $self = shift();

	$self->_abstract_method();
}

# Revoke a token.
sub revoke_token {
	my $self = shift();

	$self->_abstract_method();
}

# Getter/setter for internal users
sub _client_id {
	my $self = shift();
	my $field = '_client_id';
	my $value = shift();

	return $self->_field_value($field, $value);
}

# Read-only for external use
# FIXME: do we need it?
sub client_id {
	my $self = shift();

	return $self->_client_id();
}

# Getter/setter for internal users
sub _client_secret {
	my $self = shift();
	my $field = '_client_secret';
	my $value = shift();

	return $self->_field_value($field, $value);
}

# Read-only for external use
# FIXME: do we need it?
sub client_secret {
	my $self = shift();

	return $self->_client_secret();
}

# Getter/setter for internal users
sub _user_agent {
	my $self = shift();
	my $field = '_user_agent';
	my $value = shift();

	return $self->_field_value($field, $value);
}

# Read-only for external use
# FIXME: do we need it?
sub user_agent {
	my $self = shift();

	return $self->_user_agent();
}

# Getter/setter for internal users
sub _auth_token {
	my $self = shift();
	my $field = '_auth_token';
	my $value = shift();

	return $self->_field_value($field, $value);
}

# FIXME: this belongs to some obj-related or even package-related class because it's reusable everywhere.
# Read-write for external use
sub is_debugged {
	my $self = shift();
	my $value = shift();

	return $self->_is_debugged($value);
}

# Getter/setter for internal users
sub _is_debugged {
	my $self = shift();
	my $field = '_is_debugged';
	my $value = shift();

	return $self->_class_value($field, $value);
}

# Helpers
# FIXME: this belongs to some obj-related or even package-related class because it's reusable everywhere.
sub _warn {
	my $class = shift();

	my $is_debugged = $class->_is_debugged();

	if ($is_debugged) {
		warn(@_);
	}
}

sub _dump {
	my $class = shift();
	my $header = shift();
	my $is_debugged = $class->_is_debugged();

	# FIXME: check for $header

	if ($is_debugged) {
		warn "${header}:";

		# FIXME: refactor this to some kind of log/debug facility.
		warn '=== BEGIN DUMP ===';
		use Data::Dumper;
		print STDERR Dumper(
			[
				@_
			]
		) . "\n";
		warn '=== END DUMP ===';
	}
}

sub _token_helper {
	my $self = shift();

	$self->_abstract_method();
}

sub _api_helper {
	my $self = shift();

	$self->_abstract_method();
}

sub _is_raw_response_valid {
	my $self = shift();

	$self->_abstract_method();
}

sub _is_api_response_valid {
	my $self = shift();

	$self->_abstract_method();
}

1;

