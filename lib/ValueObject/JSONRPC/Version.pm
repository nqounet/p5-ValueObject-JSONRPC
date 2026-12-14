package ValueObject::JSONRPC::Version;
use strict;
use warnings;
use parent 'ValueObject::JSONRPC';

use constant REQUIRED_VERSION => '2.0';

use Moo;
use Types::Standard qw(Enum);
use namespace::clean;
use ValueObject::JSONRPC::X;

has 'value' => (
  is      => 'ro',
  default => sub {REQUIRED_VERSION},
  isa     => Enum ['2.0'],
);

around new => \&ValueObject::JSONRPC::X::wrap_new;

1;
__END__

=encoding utf-8

=head1 NAME

ValueObject::JSONRPC::Version — JSON-RPC protocol version value object

=head1 SYNOPSIS

  use ValueObject::JSONRPC::Version;

  # defaults to the required version
  my $v = ValueObject::JSONRPC::Version->new;
  $v->value;            # '2.0'
  "$v";                # 'ValueObject::JSONRPC::Version(2.0)' (stringification)
  $v->equals('2.0');    # true

=head1 DESCRIPTION

Immutable, read-only value object that represents the JSON-RPC protocol
version. It enforces the required version (REQUIRED_VERSION, currently
'2.0') and will die if constructed with any other value.

=head1 METHODS

=head2 new

Constructor. Optional C<value> argument which must equal the required
version; otherwise the constructor dies with the message shown below.

  JSON-RPC version MUST be '2.0', got '...'

=head2 value

Returns the version string.

=head2 equals($other)

Returns 1 if C<$other> is a C<ValueObject::JSONRPC::Version> with the same
value, 0 otherwise. Values are compared as JSON values: numbers and
strings are distinct (C<1> is not C<"1">). A raw scalar or any other
object is never equal.

=head1 AUTHOR

nqounet

=cut
