#!/usr/bin/env -S -- perl -CASD

use Carp;
use Config;
use English;
use File::Basename;
use File::Spec::Functions;
use autodie;
use strict;
use utf8;
use warnings FATAL => 'all';

my $tmp  = $ENV{RUN};
my $cpan = catfile( dirname( $Config{perlpath} ), 'cpan' );
my $lib  = $ENV{LIB};

if ( $OSNAME eq 'MSWin32' ) {
  $cpan = "$cpan.bat";
}

if ( !-x $cpan ) {
  exit;
}

my @names = qw( perlcritic perltidy );
if ( grep { !-f catfile( $lib, 'bin', $_ ) } @names ) {

  $ENV{HOME}                = $tmp;
  $ENV{PERL_LOCAL_LIB_ROOT} = $lib;
  $ENV{PERL_MB_OPT}         = "--install_base $lib";
  $ENV{PERL_MM_OPT}         = "INSTALL_BASE=$lib";
  $ENV{PERL_MM_USE_DEFAULT} = 1;
  $ENV{PERL5LIB}            = catfile( $lib, 'lib', 'perl5' );

  my @chronic;
  if ( grep { -x catfile( $_, 'chronic' ) } path() ) {
    @chronic = ( qw( chronic -- env -- ), "PERL5LIB=$ENV{PERL5LIB}" );
  }
  system( @chronic, $cpan, '-T', '-i', qw( Perl::Critic Perl::Tidy ) ) == 0
    or croak $CHILD_ERROR;

  for my $name (@names) {
    -f catfile( $lib, 'bin', $name ) or croak $ERRNO;
  }
}
