#!/usr/bin/env perl

package Wrapt::Twitch::Makefile;

use strict;
use warnings;

use ExtUtils::MakeMaker;

# FIXME: fix the naming of Local::Common::Obj and use a new name here.
WriteMakefile(
	'NAME' => 'Wrapt::Twitch',
	'VERSION_FROM' => 'lib/Wrapt/Twitch.pm',
	'PREREQ_PM' => {
		'IPC::Run3' => '0',
		'WWW::Twitch' => '0',
		'LWP::UserAgent' => '0',
		'LWP::Protocol::https' => '0',
		'Wrapt::Common::Obj' => '>= 0.8.5',
		'Wrapt::Data::Parser' => '>= 0.6.0'
	}
);

1;

