package ValueObject::JSONRPC::Result;
use strict;
use warnings;
use parent 'ValueObject::JSONRPC';

use Moo;
use Scalar::Util qw(blessed);
use namespace::clean;
use ValueObject::JSONRPC::X;

# 任意の JSON 値。生成時に検証して深いコピーを持ち、value はさらにそのコピーを返す
has 'value' => (
  is      => 'bare',
  default => sub {undef},
  coerce  => \&ValueObject::JSONRPC::_json_clone_or_keep,
  isa     => sub {
    my $err = do {
      local $@;
      eval { ValueObject::JSONRPC::_json_check($_[0]); 1 } ? undef : $@;
    };
    die "JSON-RPC result must be a JSON value: $err" if $err;
  },
);

# 同じクラスなら基底クラスの比較、それ以外は生の JSON 値として value と比べる
sub equals {
  my ($self, $other) = @_;
  return 0 unless defined $other;
  return $self->SUPER::equals($other) if blessed $other && $other->isa('ValueObject::JSONRPC');
  return eval { ValueObject::JSONRPC::_json_eq($self->{value}, $other) } ? 1 : 0;    # JSON にできない値は等しくない
}

sub value {
  die "JSON-RPC result value is read-only\n" if @_ > 1;
  ValueObject::JSONRPC::_json_clone($_[0]{value});
}

around new => \&ValueObject::JSONRPC::X::wrap_new;

1;

__END__

=encoding utf-8

=head1 NAME

ValueObject::JSONRPC::Result — JSON-RPC result value object

=head1 SYNOPSIS

    use ValueObject::JSONRPC::Result;
    my $r = ValueObject::JSONRPC::Result->new(value => { ok => 1 });

=head1 DESCRIPTION

Represents the JSON-RPC C<result> member. The value may be any JSON
value: scalar, array, object or null.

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

=head2 new(value => $val)

Constructor; C<value> may be undef for a null result. Throws
L<ValueObject::JSONRPC::X::InvalidRequest> for a value that is not JSON.

=head2 value

Returns a deep copy of the value.

=head2 equals($other)

Compare with another result object or a raw JSON value (scalar,
array/hash reference). Returns 1 when both encode to the same canonical
JSON: hash key order is ignored, while numbers, strings and booleans are
distinct (C<1>, C<"1"> and C<true> are all different). C<undef> as the
argument returns 0.

=head1 AUTHOR

nqounet

=cut
