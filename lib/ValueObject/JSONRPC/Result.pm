package ValueObject::JSONRPC::Result;
use strict;
use warnings;
use parent 'ValueObject::JSONRPC';

use Moo;
use namespace::clean;
use ValueObject::JSONRPC::X;

has 'value' => (
  is      => 'ro',
  default => sub {undef},
  isa     => sub {
    my $v = $_[0];
    return if !defined $v;    # null is allowed
    if (ref $v) {
      my $r = ref $v;
      unless ($r eq 'ARRAY' || $r eq 'HASH' || $r eq 'JSON::PP::Boolean') {
        die qq{JSON-RPC result must be a JSON value (scalar, array, object or null), got ref '$r'};
      }
    }

    # non-ref scalars are allowed
  },
);

sub equals {
  my ($self, $other) = @_;
  return 0 unless defined $other;

  # 同じクラスなら value 同士、それ以外は生の JSON 値（スカラー / 配列 / ハッシュ）と比べる
  my $v = ref $other eq ref $self ? $other->value : $other;
  return ValueObject::JSONRPC::_json_eq($self->value, $v);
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

Represents the JSON-RPC `result` member. The value may be any JSON
value: scalar, array, object or null.

=head1 METHODS

=head2 new(value => $val)

Constructor; C<value> may be undef for a null result.

=head2 equals($other)

Compare with another result object or a raw JSON value (scalar,
array/hash reference). Returns 1 when both encode to the same canonical
JSON: hash key order is ignored, while numbers, strings and booleans are
distinct (C<1>, C<"1"> and C<true> are all different). C<undef> as the
argument returns 0.

=head1 AUTHOR

nqounet

=cut
