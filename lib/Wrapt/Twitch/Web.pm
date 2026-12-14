#!/usr/bin/env perl

package Wrapt::Twitch::Web;

use strict;
use warnings;

# FIXME: fix naming of Common::Obj and use a new one here.
use base qw(Wrapt::Twitch::Abstract);

use fields qw(_parser_obj _client_obj);

use URI::Escape qw(uri_escape);

#use constant WEB_TOKEN_PRODUCT => 'token';
#use constant WEB_API_PRODUCT => 'api';
use constant WEB_STREAMS_ENDPOINT => 'streams';
use constant WEB_GET_METHOD => 'GET';
use constant WEB_CHANNEL_FIELD => 'user_login';
use constant WEB_GRANT_TYPE => 'client_credentials';

use constant API_REQUEST_CONTENT_TYPE => 'application/x-www-form-urlencoded';

# Constructor.
sub new {
	my $self = shift();
	
	my $user_agent = $_[2];

	my $client_obj = _client_factory($user_agent);

	my $is_client_obj_valid = (defined($client_obj));

	unless ($is_client_obj_valid) {
		warn "Could not get a valid 'client_obj' from external HTTP User Agent factory.";

		return undef;
	}

	my $parser_obj = _parser_factory();

	my $is_parser_obj_valid = (defined($parser_obj));

	unless ($is_parser_obj_valid) {
		warn "Could not get a valid 'parser_obj' from external parser factory.";

		return undef;
	}

	$self = $self->SUPER::new(@_);

	$self->_client_obj($client_obj);
	$self->_parser_obj($parser_obj);

	return $self;
}

# API client object creator.
sub _client_factory {
	my $client_obj = undef;

	my $user_agent = shift();

	# FIXME: use Wrapt::Client::Web which would be using LWP or HTTP::Tiny or whatever under the hood.

#	use HTTP::Tiny;
#	$client_obj = HTTP::Tiny->new(
#		'agent' => $user_agent
#	);

	use LWP::UserAgent;
	$client_obj = LWP::UserAgent->new(
		'agent' => $user_agent
	);

	return $client_obj;
}

# Getter/setter for internal users.
sub _client_obj {
	my $self = shift();
	my $field = '_client_obj';
	my $value = shift();

	return $self->_field_value($field, $value);
}

# Read-only for external parties.
sub client_obj {
	my $self = shift();

	return $self->_client_obj();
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
# TODO: check if we could do multiple.
sub is_channel_live {
	my $self = shift();

	my $channel_name = shift();

	my $is_channel_live = undef;

	my $client_id = $self->_client_id();

	my $is_client_id_valid = (defined($client_id));

	unless ($is_client_id_valid) {
		warn "Invalid client ID.";
	}

	my $is_channel_name_valid = (defined($channel_name) and ($channel_name ne ''));

	unless ($is_channel_name_valid) {
		warn "Invalid channel name.";
	}

	my $are_params_valid = ($is_client_id_valid && $is_channel_name_valid);

	if ($are_params_valid) {
		my $api_endpoint = WEB_STREAMS_ENDPOINT();
		my $api_method = WEB_GET_METHOD();

		my $api_channel_name_field = WEB_CHANNEL_FIELD();

		my %api_params = ($api_channel_name_field => $channel_name);

		my $auth_token = $self->get_working_token();

		my $is_token_valid = defined($auth_token);

		if ($is_token_valid) {
			my $api_response = $self->_api_helper($client_id, $auth_token, $api_method, $api_endpoint, %api_params);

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
		warn "Invalid parameter(s), can't check channel status.";
	}

	return $is_channel_live;
}

#sub create_token {
#}

sub get_current_token {
	my $self = shift();

	return $self->_unsupported_method();
}

#sub validate_token {
#}

#sub revoke_token {
#}

### Helpers.

# TODO: these two belong to Wrapt::Twitch::API::* or something so we can reuse them.
# API helper.
sub _api_helper {
	my $self = shift();

	my $client_id = shift();
	my $auth_token = shift();
	my $method = shift();
	my $endpoint = shift();

	my $response = undef;

	my $is_client_id_valid = (defined($client_id));

	unless ($is_client_id_valid) {
		warn "Invalid client ID.";
	}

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

	my $are_params_valid = ($is_method_valid && $is_endpoint_valid && $is_token_valid && $is_client_id_valid);

	if ($are_params_valid) {
		my $generated_query_params = _generate_query_params(@_);

		my $are_generated_params_valid = defined($generated_query_params);

		if ($are_generated_params_valid) {
			#my $query_string = uri_escape($generated_query_params);
			my $query_string = $generated_query_params;

			my $http_params = {
				'headers' => {
					'Authorization' => "Bearer ${auth_token}",
					'Client-Id' => "${client_id}"
				}
			};

			my $url = "https://api.twitch.tv/helix/${endpoint}?${query_string}";

			$self->_dump(
				'Request dump',
				$method,
				$url,
				$http_params
			);

			$response = $self->_get_response($method, $url, $http_params);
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
		"$_=$params{$_}"
	} keys(%params);

	my $are_processed_params_valid = scalar(@processed_params);
	
	if ($are_processed_params_valid) {
		my $raw_query_params = join('&', @processed_params);

		$generated_query_params = $raw_query_params;
	}
	else {
		warn "Failed to process params before generation.";
	}

	return $generated_query_params;
}

sub _get_response {
	my $self = shift();

	my $method = shift();
	my $url = shift();
	my $http_params = shift();

	my $response = undef;

	my $is_method_valid = (defined($method));

	unless ($is_method_valid) {
		warn "Invalid or missing method name.";
	}

	my $is_url_valid = (defined($url));

	unless ($is_url_valid) {
		warn "Invalid or missing URL.";
	}

	my $are_http_params_valid = (defined($http_params) && (ref($http_params) eq 'HASH'));

	unless ($are_http_params_valid) {
		warn "Invalid or missing HTTP request params.";
	}

	my $are_params_valid = ($is_method_valid && $is_url_valid && $are_http_params_valid);

	if ($are_params_valid) {
		my $client_obj = $self->_client_obj();

		# FIXME: HTTP::Tiny version, move it to corresponding class.
		#my $raw_response = $client_obj->request($method, $url, $http_params);

		# FIXME: LWP verion, move it to corresponding class.
		use HTTP::Request ();

		my $request = undef;

		use HTTP::Headers ();
		my $headers = HTTP::Headers->new(%{$http_params->{'headers'}});

		my $content = $http_params->{'content'};

		$self->_dump(
			'Headers',
			$headers
		);

		$self->_dump(
			'Content',
			$content
		);

#		my $is_content_defined = defined($content);
#
#		if ($is_content_defined) {
#			warn "Generating a request with some content";
#
			$request = HTTP::Request->new($method, $url, $headers, $content);
#		}
#		else {
#			warn "Generating a request without any content";
#
#			$request = HTTP::Request->new($method, $url, $headers);
#		}

		$self->_dump(
				'Request',
				$request->as_string
		);

		my $response_obj = $client_obj->request($request);

		my $raw_response = {
			'success' => $response_obj->is_success(),
			'content' => $response_obj->content()
		};

		my $is_raw_response_valid = $self->_is_raw_response_valid($raw_response);

		if ($is_raw_response_valid) {
			# FIXME: rename to raw_content?
			my $json_response = $raw_response->{'content'};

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

					$self->_dump(
						'Raw response dump',
						$raw_response
					);
				}
			}
			else {
				warn "Invalid parser object, can't parse the response.";
			}
		}
		else {
			warn "Invalid raw API response.";

			$self->_dump(
					'Raw response dump',
					$raw_response
			);

			$self->_dump (
				'Failed request dump',
				$request
			);
		}
	}
	else {
		warn "Invalid parameter(s), can't make an HTTP request";
	}

	return $response;
}

# FIXME: Introduce a separate entity for tokens.
# Token helper.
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
			my $raw_response = undef;

			# FIXME: we can have it as actual methods at SUPER 
			my $create_action_id = __PACKAGE__->TOKEN_ACTION_CREATE();
			my $revoke_action_id = __PACKAGE__->TOKEN_ACTION_REVOKE();
			my $validate_action_id = __PACKAGE__->TOKEN_ACTION_VALIDATE();

			if ($action == $create_action_id) {
				my $grant_type = WEB_GRANT_TYPE();

				my %params = (
					'client_id' => $client_id,
					'client_secret' => $client_secret,
					'grant_type' => $grant_type
				);

				my $generated_query_params = _generate_query_params(%params);

				my $are_generated_params_valid = defined($generated_query_params);

				my $content_type = API_REQUEST_CONTENT_TYPE();

				if ($are_generated_params_valid) {
					my $http_params = {
						'content' => $generated_query_params,
						'headers' => {
            	'content-type' => $content_type
						}
					};

					my $url = "https://id.twitch.tv/oauth2/token";
					my $method = 'POST';

					$response = $self->_get_response($method, $url, $http_params);
				}
				else {
					warn "Failed to generate query params.";
				}
			}
			elsif ($action == $revoke_action_id) {
				if ($is_token_valid) {
					# FIXME: implementation
				}
				else {
					warn "Invalid auth token.";
				}
			}
			elsif ($action == $validate_action_id) {
				if ($is_token_valid) {
					# FIXME: implementation
				}
				else {
					warn "Invalid auth token.";
				}
			}
			else {
				warn "Invalid or unsupported action: [${action}].";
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

# Parser
# TODO: these belongs to Wrapt::Twitch::API::Parser::* ?
sub _is_raw_response_valid {
	my $self = shift();

	my $raw_response = shift();

	my $is_raw_response_valid = undef;

	# FIXME: we need to extinguish between no response (connectivity issues) and no success response (4xx and such).
	# FIXME: introduce one more method.
	$is_raw_response_valid = 
		defined($raw_response) &&
		(
			exists($raw_response->{'success'}) &&
			$raw_response->{'success'}
		) &&
		exists($raw_response->{'content'}
	);

	return $is_raw_response_valid;
}

sub _is_api_response_valid {
	my $self = shift();

	my $api_response = shift();

	my $is_api_response_valid = $self->_is_raw_response_valid($api_response) && exists($api_response->{'parsed_response'});

	return $is_api_response_valid;
}

1;

