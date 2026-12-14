package ValueObject::JSONRPC::Id;
use strict;
use warnings;
use parent 'ValueObject::JSONRPC';

use Moo;
use B               ();
use Types::Standard qw(Maybe Str Num);
use Type::Tiny      ();
use namespace::clean;
use ValueObject::JSONRPC::X;

has 'value' => (
  is      => 'ro',
  default => sub {undef},

  # 文字列か有限の数値（Inf / NaN は JSON にできない）か null
  isa => Maybe [
    Type::Tiny->new(
      name       => 'StrOrFiniteNum',
      parent     => Str | Num,
      constraint => sub {
        (B::svref_2object(\$_)->FLAGS & B::SVf_POK) || ValueObject::JSONRPC::_is_finite($_);
      },
    )
  ],
);

around new => \&ValueObject::JSONRPC::X::wrap_new;

1;

__END__

=encoding utf-8

=head1 NAME

ValueObject::JSONRPC::Id — JSON-RPC id value object

=head1 SYNOPSIS

    use ValueObject::JSONRPC::Id;
    my $id = ValueObject::JSONRPC::Id->new(value => 123);

=head1 DESCRIPTION

Value object for the JSON-RPC C<id> member. The id may be a string,
a finite number or null (C<undef>). References and Inf / NaN are rejected.

=head1 METHODS

=head2 new(value => $val)

Constructor; C<value> may be undef for a null id.

=head2 value

Returns the id value.

=head2 equals($other)

Returns 1 if C<$other> is a C<ValueObject::JSONRPC::Id> with the same
value, 0 otherwise. Values are compared as JSON values: numbers and
strings are distinct (C<1> is not C<"1">). A raw scalar or any other
object is never equal.

=head1 AUTHOR

nqounet

=cut
