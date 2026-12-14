#!/usr/bin/env perl

package Wrapt::Twitch::CLI;

use strict;
use warnings;

# FIXME: fix naming of Common::Obj and use a new one here.
use base qw(Wrapt::Twitch::Abstract);

use fields qw(_parser_obj);

use constant CLI_COMMAND => 'twitch';
use constant CLI_TOKEN_PRODUCT => 'token';
use constant CLI_API_PRODUCT => 'api';
use constant CLI_STREAMS_ENDPOINT => 'streams';
use constant CLI_GET_METHOD => 'get';
use constant CLI_CHANNEL_FIELD => 'user_login';

# Timeout for running a command in seconds, should be more than enough to get a response.
use constant CLI_TIMEOUT => 2 * 60;

# Constructor.
sub new {
	my $self = shift();
	
	my $parser_obj = $self->_parser_factory();

	my $is_parser_obj_valid = (defined($parser_obj));

	unless ($is_parser_obj_valid) {
		warn "Could not get a valid 'parser_obj' from external parser factory.";

		return undef;
	}

	$self = $self->SUPER::new(@_);

	$self->_parser_obj($parser_obj);

	return $self;
}

# Parser object creator.
sub _parser_factory {
	my $parser_obj = undef;

	use Wrapt::Data::Parser;

	my $parser_id = Wrapt::Data::Parser::JSON_PARSER_ID();

	$parser_obj = Wrapt::Data::Parser->new($parser_id);

	return $parser_obj;
}

# Getter/setter for internal users.
sub _parser_obj {
	my $self = shift();
	my $field = '_parser_obj';
	my $value = shift();

	return $self->_field_value($field, $value);
}

# Read-only for external parties.
sub parser_obj {
	my $self = shift();

	return $self->_parser_obj();
}

# Check if the channel is live.
# FIXME: we can do multiple, so make it possible, check for API limit tho.
sub is_channel_live {
	my $self = shift();
	my $channel_name = shift();

	my $is_channel_live = undef;

	my $is_channel_name_valid = (defined($channel_name) and ($channel_name ne ''));

	if ($is_channel_name_valid) {
		my $api_endpoint = CLI_STREAMS_ENDPOINT();
		my $api_method = CLI_GET_METHOD();

		my $api_channel_name_field = CLI_CHANNEL_FIELD();

		my %api_params = ($api_channel_name_field => $channel_name);

		my $auth_token = $self->get_working_token();

		my $is_token_valid = defined($auth_token);

		if ($is_token_valid) {
			my $api_response = $self->_api_helper($auth_token, $api_method, $api_endpoint, %api_params);

			my $is_api_response_valid = $self->_is_api_response_valid($api_response);

			if ($is_api_response_valid) {
				my $stream_type = $api_response->{'parsed_response'}->{'data'}->[0]->{'type'};
				
				$is_channel_live = defined($stream_type) && ($stream_type eq 'live');
			}
			else {
				warn "Invalid API response.";
			}
		}
		else {
			warn "Couldn't get a valid token to check channel status";
		}
	}
	else {
		warn "Got invalid channel name: [${channel_name}].";
	}

	return $is_channel_live;
}

#sub create_token {
#}

# Unsupported with this implementation.
sub get_current_token {
	my $self = shift();

	return $self->_unsupported_method();
}

# NOTE: this should rely on exit code rather than output
#sub validate_token {
#}

#sub revoke_token {
#}

sub _api_helper {
	my $self = shift();

	my $auth_token = shift();
	my $method = shift();
	my $endpoint = shift();

	my $response = undef;

	my $is_method_valid = (defined($method));

	unless ($is_method_valid) {
		warn "Invalid or missing method name.";
	}

	my $is_endpoint_valid = (defined($endpoint));

	unless ($is_endpoint_valid) {
		warn "Invalid or missing endpoint.";
	}

	my $is_token_valid = (defined($auth_token));

	unless ($is_token_valid) {
		warn "Invalid or missing token.";
	}

	my $are_params_valid = ($is_method_valid && $is_endpoint_valid && $is_token_valid);

	if ($are_params_valid) {
		my $generated_query_params = _generate_query_params(@_);

		my $are_generated_params_valid = defined($generated_query_params);

		if ($are_generated_params_valid) {
			my $command = CLI_COMMAND();

			my $full_command = qq/"${command}" api "${method}" "${endpoint}" ${generated_query_params}/;

			my $raw_response = _command_response($full_command);

			my $is_response_valid = $self->_is_raw_response_valid($raw_response);

			if ($is_response_valid) {
				my $json_response = $raw_response->{'raw_output'};

				my $parser_obj = $self->_parser_obj();

				my $is_parser_valid = defined($parser_obj);

				if ($is_parser_valid) {
					my $parsed_response = $parser_obj->parse_string($json_response);

					my $is_parsed_response_valid = defined($parsed_response);

					if ($is_parsed_response_valid) {
						$response = {
							'parsed_response' => $parsed_response,
							%{$raw_response}
						};
					}
					else {
						warn "Invalid parsed response.";
					}
				}
				else {
					warn "Invalid parser object, can't parse the response.";
				}
			}
			else {
				warn "Invalid raw API response.";
			}
		}
		else {
			warn "Failed to generate query params.";
		}
	}
	else {
		warn "Invalid parameter(s), can't make an API call.";
	}

	return $response;
}

sub _generate_query_params {
	# Incoming: hash of arrays, key = field name, value = array of 
	my %params = @_;

	my $generated_query_params = undef;

	my @processed_params = map {
		"-q '$_=$params{$_}'"
	} keys(%params);

	my $are_processed_params_valid = scalar(@processed_params);
	
	if ($are_processed_params_valid) {
		$generated_query_params = join(' ', @processed_params);
	}
	else {
		warn "Failed to process params before generation.";
	}

	return $generated_query_params;
}

sub _token_helper {
	my $self = shift();

	my $client_id = shift();
	my $client_secret = shift();
	my $action = shift();
	my $auth_token = shift();

	my $response = undef;

	my $is_token_valid = (defined($auth_token));

	my $is_client_id_valid = (defined($client_id));

	unless ($is_client_id_valid) {
		warn "Invalid client ID.";
	}

	my $is_client_secret_valid = (defined($client_secret));

	unless ($is_client_secret_valid) {
		warn "Invalid client secret.";
	}

	my $are_client_params_valid = ($is_client_id_valid && $is_client_secret_valid);

	if ($are_client_params_valid) {
		# Check for specific actions (create, revoke, validate).
		my $is_action_valid = (defined($action));

		if ($is_action_valid) {
			my $command = CLI_COMMAND();
			my $raw_response = undef;

			# FIXME: we can have it as actual methods at SUPER 
			my $create_action_id = __PACKAGE__->TOKEN_ACTION_CREATE();
			my $revoke_action_id = __PACKAGE__->TOKEN_ACTION_REVOKE();
			my $validate_action_id = __PACKAGE__->TOKEN_ACTION_VALIDATE();

			# FIXME: generate command separately.
			if ($action == $create_action_id) {
				my $full_command = qq/"${command}" token --client-id="${client_id}" --secret="${client_secret}"/;

				$raw_response = _command_response($full_command); 
			}
			elsif ($action == $revoke_action_id) {
				if ($is_token_valid) {
					my $full_command = qq/"${command}" token --revoke "{$auth_token}" --client_id="${client_id}" --secret="${client_secret}"/;

					$raw_response = _command_response($full_command); 
				}
				else {
					warn "Invalid auth token.";
				}
			}
			elsif ($action == $validate_action_id) {
				if ($is_token_valid) {
					my $full_command = qq/"${command}" token --validate "{$auth_token}" --client_id="${client_id}" --secret="${client_secret}"/;

					$raw_response = _command_response($full_command); 
				}
				else {
					warn "Invalid auth token.";
				}
			}
			else {
				warn "Invalid or unsupported action: [${action}].";
			}
			
			my $is_raw_response_valid = $self->_is_raw_response_valid($raw_response);

			if ($is_raw_response_valid) {
				# NOTE: Token API response is just simple text in STDERR of command.
				my ($auth_token) = ($raw_response->{'raw_error'} =~ m<\d{4}/\d{2}/\d{2} \d{2}:\d{2}:\d{2} App Access Token: (\w+)>);

				my $parsed_response = {
					'access_token' => $auth_token
				};

				$response = {
					'parsed_response' => $parsed_response,
					%{$raw_response}
				};
			}
			else {
				warn "Invalid raw API response.";
			}
		}
		else {
			warn "Invalid or missing action.";
		}
	}
	else {
		warn "Invalid or missing client_id/client_secret.";
	}

	return $response;
}

# TODO: it belongs to some general CLI package/module.
sub _command_response {
	my $full_command = shift();

	my $response = undef;

	my $is_command_valid = defined($full_command) && ($full_command ne '');

	if ($is_command_valid) {
		use IPC::Run3;

		my ($raw_output, $raw_error);

		# Safely running a command w/ timeout and output capture (both STDIN and STDOUT).
		my $timeout_message = '_command_response-command_timeout_' . "\n";
		eval {
			local $SIG{ALRM} = sub { die "${timeout_message}" };
			
			my $timeout = CLI_TIMEOUT();
			alarm($timeout);

			# FIXME: debug
			warn "Running a command [${full_command}] with a timeout [${timeout}].";

			run3($full_command, undef, \$raw_output, \$raw_error);

			alarm(0);
		};

		if ($@) {
			if ($@ eq $timeout_message) {
				warn "Command execution timeout reached.";
			}
			else {
				warn "Command execution error: [${@}].";
			}
		}
		
		my $exit_code = $?;

		$response = {
			'raw_output' => $raw_output,
			'raw_error' => $raw_error,
			'exit_code' => $exit_code
		};
	}
	else {
		warn "Invalid or missing command: [${full_command}].";
	}

	return $response;
}

# Check if we got a valid response 
sub _is_raw_response_valid {
	my $self = shift();
	my $raw_response = shift();

	my $is_raw_response_valid = defined($raw_response) && (ref($raw_response) eq 'HASH') && (exists($raw_response->{'raw_output'}) && exists($raw_response->{'raw_error'}) && exists($raw_response->{'exit_code'}));

	return $is_raw_response_valid;
}

sub _is_api_response_valid {
	my $self = shift();
	my $api_response = shift();

	my $is_api_response_valid = $self->_is_raw_response_valid($api_response) && (exists($api_response->{'parsed_response'}));

	return $is_api_response_valid;
}

1;

