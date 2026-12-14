package ValueObject::JSONRPC::Params;
use strict;
use warnings;
use parent 'ValueObject::JSONRPC';

use Moo;
use Types::Standard qw(ArrayRef HashRef);
use namespace::clean;
use ValueObject::JSONRPC::X;

# 配列（位置引数）かオブジェクト（名前付き引数）。中身も JSON 値に限る。
# 生成時に検証して深いコピーを持ち、value はさらにそのコピーを返す
has 'value' => (
  is       => 'bare',
  required => 1,
  coerce   => \&ValueObject::JSONRPC::_json_clone_or_keep,
  isa      => sub {
    (ArrayRef | HashRef)->assert_valid($_[0]);
    my $err = do {
      local $@;
      eval { ValueObject::JSONRPC::_json_check($_[0], 'params'); 1 } ? undef : $@;
    };
    die "JSON-RPC params must contain only JSON values: $err" if $err;
  },
);

sub value {
  die "JSON-RPC params value is read-only\n" if @_ > 1;
  ValueObject::JSONRPC::_json_clone($_[0]{value});
}

around new => \&ValueObject::JSONRPC::X::wrap_new;

1;

__END__

=encoding utf-8

=head1 NAME

ValueObject::JSONRPC::Params — JSON-RPC params value object

=head1 SYNOPSIS

    use ValueObject::JSONRPC::Params;
    my $p = ValueObject::JSONRPC::Params->new(value => { x => 1 });

=head1 DESCRIPTION

Represents the JSON-RPC C<params> member which must be an array or
object (an arrayref or hashref) whose elements are JSON values.

A JSON value is C<undef> (null), a string, a finite number,
C<JSON::PP::Boolean> (or C<\1> / C<\0>), or an array/hash reference whose
elements are JSON values. Perl's own booleans (C<!!1>, C<!!0>) are booleans
only on perl 5.36 and later; on older perls JSON::PP sends them as C<1> and
C<"">, and they compare accordingly. Anything else, nested or not (code refs, globs,
other objects, circular references, Inf / NaN), is rejected.

The constructor keeps a deep copy, and the accessor returns a fresh deep
copy each time, so neither changing the argument afterwards nor changing
the returned structure affects the object. Passing an argument to the
accessor dies.

=head1 METHODS

=head2 new(value => $arrayref|$hashref)

Constructor; C<value> must be an arrayref or hashref. Throws
L<ValueObject::JSONRPC::X::InvalidParams> otherwise.

=head2 value

Returns a deep copy of the value.

=head2 equals($other)

Returns 1 if C<$other> is a C<ValueObject::JSONRPC::Params> with the same
value, 0 otherwise. Values are compared as JSON values: hash key order
is ignored, while numbers and strings are distinct. A raw scalar or any other
object is never equal.

=head1 AUTHOR

nqounet

=cut
