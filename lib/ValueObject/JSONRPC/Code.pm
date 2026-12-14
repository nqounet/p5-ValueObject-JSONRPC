package ValueObject::JSONRPC::Code;
use strict;
use warnings;
use parent 'ValueObject::JSONRPC';

use Moo;
use namespace::clean;
use ValueObject::JSONRPC::X;
use Scalar::Util qw(looks_like_number);

has 'value' => (
  is       => 'ro',
  required => 1,
  isa      => sub {
    my $v = $_[0];
    if (ref $v) {
      die qq{JSON-RPC code MUST be an integer, got ref};
    }
    unless (defined $v) {
      die qq{JSON-RPC code MUST be an integer, got '<undef>'};
    }

    # must be a numeric scalar (reject non-numeric strings)
    unless (looks_like_number($v)) {
      die qq{JSON-RPC code MUST be an integer, got '} . ValueObject::JSONRPC::_display($v) . qq{' };
    }

    # reject numeric strings: it must be what JSON::PP encodes as a number
    unless (ValueObject::JSONRPC::_is_json_number($v)) {
      die qq{JSON-RPC code MUST be an integer, got '} . ValueObject::JSONRPC::_display($v) . qq{' };
    }

    # must be a finite integer value (Inf == int(Inf) holds, so check finiteness first)
    unless (ValueObject::JSONRPC::_is_finite($v) && $v == int($v)) {
      die qq{JSON-RPC code MUST be an integer, got '} . ValueObject::JSONRPC::_display($v) . qq{' };
    }
  },
);

around new => \&ValueObject::JSONRPC::X::wrap_new;

1;

__END__

=encoding utf-8

=head1 NAME

ValueObject::JSONRPC::Code — JSON-RPC error code value object

=head1 SYNOPSIS

    use ValueObject::JSONRPC::Code;
    my $c = ValueObject::JSONRPC::Code->new(value => 123);

=head1 DESCRIPTION

Immutable value object representing a JSON-RPC error code. The code
must be an integer.

=head1 METHODS

=head2 new(value => $int)

Constructor; C<value> is required and must be a finite integer (a
number, not a numeric string).

=head2 value

Returns the integer code.

=head2 equals($other)

Returns 1 if C<$other> is a C<ValueObject::JSONRPC::Code> with the same
value, 0 otherwise. Values are compared as JSON values: numbers and
strings are distinct (C<1> is not C<"1">). A raw scalar or any other
object is never equal.

=head1 AUTHOR

nqounet

=cut
