package ValueObject::JSONRPC::Id;
use strict;
use warnings;
use parent 'ValueObject::JSONRPC';

use Moo;
use Types::Standard qw(Maybe Str Num);
use Type::Tiny      ();
use namespace::clean;
use ValueObject::JSONRPC::X;

has 'value' => (
  is      => 'ro',
  default => sub {undef},

  # 文字列か有限の数値（Inf / NaN は JSON にできない）か null
  isa => Type::Tiny->new(
    name       => 'StrOrFiniteNumOrNull',
    parent     => Maybe [Str | Num],
    constraint => sub {
      !defined $_ || !ValueObject::JSONRPC::_is_json_number($_) || ValueObject::JSONRPC::_is_finite($_);
    },

    # Inf / NaN の表記は Perl のバージョンで異なるので揃えて表示する
    message => sub {
      my $shown = ref $_ ? Type::Tiny::_dd($_) : 'Value "' . ValueObject::JSONRPC::_display($_) . '"';
      return qq{$shown did not pass type constraint "StrOrFiniteNumOrNull"};
    },
  ),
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
