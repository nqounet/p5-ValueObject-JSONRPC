package ValueObject::JSONRPC::MethodName;
use strict;
use warnings;
use parent 'ValueObject::JSONRPC';

use Moo;
use Types::Standard qw(Str);
use namespace::clean;
use ValueObject::JSONRPC::X;

has 'value' => (
  is       => 'ro',
  required => 1,
  isa      => Str->where(
    sub {
      # must be a string, not a number. Checked first: length() below
      # stringifies the value, which marks a number as a string on old perls.
      # The content may still look numeric: "123" is a valid method name.
      return 0 if ValueObject::JSONRPC::_is_json_number($_);

      # must be non-empty
      return 0 unless length $_ > 0;

      return 1;
    }
  ),
);

# Names beginning with 'rpc.' are reserved for rpc-internal methods and
# extensions. They are valid method names; a server that does not implement
# them answers with Method not found (-32601) and the request's id.
sub is_reserved { $_[0]->value =~ /\Arpc\./ ? 1 : 0 }

around new => \&ValueObject::JSONRPC::X::wrap_new;

1;
__END__

=encoding utf-8

=head1 NAME

ValueObject::JSONRPC::MethodName — JSON-RPC method name value object

=head1 SYNOPSIS

  use ValueObject::JSONRPC::MethodName;

  my $m = ValueObject::JSONRPC::MethodName->new(value => 'math.add');
  $m->value;             # 'math.add'
  "${m}";               # 'math.add'
  $m->equals('math.add'); # true

=head1 DESCRIPTION

Immutable, read-only value object representing the JSON-RPC C<method>
member. Per the JSON-RPC 2.0 specification the method is a String;
this implementation requires it to be non-empty. Its content is not
restricted otherwise: a numeric-looking string such as C<"123"> is a
valid name, but a Perl number (e.g. a JSON number) is rejected.

Names beginning with C<rpc.> are reserved for rpc-internal methods and
extensions. They are accepted (see L</is_reserved>), so that a received
request can be answered with Method not found (-32601) and its C<id>
instead of being rejected as an Invalid Request.

This implementation also rejects leading/trailing whitespace,
control characters, leading/trailing dots, and empty segments (two
consecutive dots). It rejects references / objects even if they overload
stringification; only plain scalar strings are accepted.

=head1 METHODS

=head2 new

Constructor. Requires C<value> which must be a non-empty string.
Otherwise the constructor throws L<ValueObject::JSONRPC::X::InvalidRequest>.

=head2 value

Accessor that returns the method name string.

=head2 is_reserved

Returns 1 if the name begins with C<rpc.>, 0 otherwise.

=head2 equals($other)

Returns 1 if C<$other> is a C<ValueObject::JSONRPC::MethodName> with the same
value, 0 otherwise. Values are compared as JSON values: numbers and
strings are distinct (C<1> is not C<"1">). A raw scalar or any other
object is never equal.

=head1 AUTHOR

nqounet

=cut
