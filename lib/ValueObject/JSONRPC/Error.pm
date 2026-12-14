package ValueObject::JSONRPC::Error;
use strict;
use warnings;
use parent 'ValueObject::JSONRPC';

use Moo;
use namespace::clean;
use ValueObject::JSONRPC::X;

has 'code' => (
  is       => 'ro',
  required => 1,
  isa      => sub {
    my $c = $_[0];

    # must be a ValueObject::JSONRPC::Code instance
    die qq{JSON-RPC error code must be a ValueObject::JSONRPC::Code} unless ref $c && ref $c eq 'ValueObject::JSONRPC::Code';
  },
);

has 'message' => (
  is       => 'ro',
  required => 1,
  isa      => sub {
    my $m = $_[0];

    # 文字列であること（空文字列は可）。JSON の数値や Perl の数値は不可
    unless (defined $m && !ref $m && ref \$m eq 'SCALAR' && !ValueObject::JSONRPC::_is_json_number($m)) {
      die qq{JSON-RPC error message must be a string};
    }
  },
);

# 任意の JSON 値（省略可）。生成時に検証して深いコピーを持ち、data はさらにそのコピーを返す
has 'data' => (
  is     => 'bare',
  coerce => \&ValueObject::JSONRPC::_json_clone_or_keep,
  isa    => sub {
    my $err = do {
      local $@;
      eval { ValueObject::JSONRPC::_json_check($_[0], 'data'); 1 } ? undef : $@;
    };
    die "JSON-RPC error data must be a JSON value: $err" if $err;
  },
);

sub data {
  die "JSON-RPC error data is read-only\n" if @_ > 1;
  ValueObject::JSONRPC::_json_clone($_[0]{data});
}

around new => \&ValueObject::JSONRPC::X::wrap_new;

1;

__END__

=encoding utf-8

=head1 NAME

ValueObject::JSONRPC::Error — JSON-RPC error value object

=head1 SYNOPSIS

    use ValueObject::JSONRPC::Error;
    my $err = ValueObject::JSONRPC::Error->new(
        code => ValueObject::JSONRPC::Code->new(value => -32600),
        message => 'Invalid Request',
        data => { detail => '...' }
    );

=head1 DESCRIPTION

Value object representing the JSON-RPC C<error> structure. It holds
a C<code> (L<ValueObject::JSONRPC::Code>), a C<message> and an optional
C<data>.

C<message> must be a string (the empty string is allowed); a number,
including a JSON number, is rejected.

C<data> may be any JSON value. (A JSON value is C<undef> (null), a string, a finite number,
C<JSON::PP::Boolean> (or C<\1> / C<\0>), or an array/hash reference whose
elements are JSON values. Perl's own booleans (C<!!1>, C<!!0>) are booleans
only on perl 5.36 and later; on older perls JSON::PP sends them as C<1> and
C<"">, and they compare accordingly. Anything else, nested or not (code refs, globs,
other objects, circular references, Inf / NaN), is rejected.)

The constructor keeps a deep copy, and the accessor returns a fresh deep
copy each time, so neither changing the argument afterwards nor changing
the returned structure affects the object. Passing an argument to the
accessor dies.

=head1 METHODS

=head2 new(%args)

Constructor; requires C<code> and C<message>, optional C<data>.

=head2 code, message, data

Accessors for the corresponding members. C<data> returns a deep copy.

=head2 equals($other)

Returns 1 if C<$other> is a C<ValueObject::JSONRPC::Error> with the
same code, message and data, 0 otherwise.
C<data> is compared as a JSON value: hash key order is ignored, while
numbers, strings and booleans are distinct. Omitted and C<undef> data
are both null and therefore equal.

=head1 AUTHOR

nqounet

=cut
