package ValueObject::JSONRPC;
use strict;
use warnings;
use version;

our $VERSION = version->declare("v0.1.0");

use Data::Dumper qw(DumperX);
use Scalar::Util qw(blessed refaddr);
use B ();

sub to_string {
  local $Data::Dumper::Indent    = 0;
  local $Data::Dumper::Terse     = 1;
  local $Data::Dumper::Quotekeys = 0;
  local $Data::Dumper::Sortkeys  = 1;
  DumperX($_[0]);
}

# 値オブジェクト同士は「同じクラス」かつ「JSON 値として同じ中身」なら等しい。
# 生の値とは等しくない（Result だけは生の JSON 値とも比べられる）。
sub equals {
  my ($self, $other) = @_;
  return 0 unless blessed $other && ref $other eq ref $self;
  return _json_eq(_comparable($self), _comparable($other));
}

# 値オブジェクトを比較用の素のデータにする（undef の属性は省略と同じに扱う）
sub _comparable {
  my ($v) = @_;
  return $v unless blessed $v && $v->isa(__PACKAGE__);
  return {map { defined $v->{$_} ? ($_ => _comparable($v->{$_})) : () } keys %$v};
}

# JSON 値として等しいか（キー順は無視し、数値 / 文字列 / 真偽値は区別する）
my $CANONICAL;

sub _json_eq {
  my ($a, $b) = @_;
  require JSON::PP;
  $CANONICAL ||= JSON::PP->new->canonical->allow_nonref;
  return $CANONICAL->encode($a) eq $CANONICAL->encode($b) ? 1 : 0;
}

my $INF = 9**9**9;

# Moo の coerce 用: JSON 値なら深いコピーに、そうでなければそのまま返す（isa が理由付きで拒否する）
sub _json_clone_or_keep {
  my ($v) = @_;
  my $copy = eval { _json_clone($v) };
  return $@ ? $v : $copy;
}

# 検証のみ（コピーを作らない）。JSON 値でなければ、どこが悪いかを示すメッセージで die する
sub _json_check {
  my ($v, $path) = @_;
  return 1 if eval { _json_clone($v, $path, undef, 1); 1 };
  _json_clone($v, $path);    # 失敗時だけ、位置付きのメッセージを得るためにもう一度たどる
}

# JSON::PP と同じ規則で「数値として encode されるスカラー」か。
# 古い Perl では数値を一度文字列として使うと POK が立つので、
# 値を文字列化する処理（length や正規表現など）より先に呼ぶこと。
sub _is_json_number {
  my $flags = B::svref_2object(\$_[0])->FLAGS;
  return ($flags & (B::SVp_IOK | B::SVp_NOK)) && !($flags & B::SVp_POK) ? 1 : 0;
}

# エラーメッセージ用の表示。Inf / NaN の表記は Perl のバージョンで異なる（inf / Inf など）ので揃える
sub _display {
  my ($v) = @_;
  return '<undef>' unless defined $v;
  if (_is_json_number($v) && !_is_finite($v)) {
    return $v != $v ? 'NaN' : $v > 0 ? 'Inf' : '-Inf';
  }
  return "$v";
}

# 数値として有限か（Inf / NaN でないか）
sub _is_finite { my ($v) = @_; !($v != $v || $v == $INF || $v == -$INF) }

# 任意の JSON 値（Result の value、Params の value、Error の data）を検証し、
# 深いコピーを返す。JSON にできない値なら理由を添えて die する。
# コピーを持つので、呼び出し側が元の配列やハッシュを書き換えても値オブジェクトは変わらない。
sub _json_clone {
  my ($v, $path, $seen, $check_only) = @_;
  no warnings 'recursion';    # JSON::PP は 512 段まで decode できる
  $path //= 'value';
  $seen ||= {};

  my $r = ref $v;
  if (!$r) {
    return undef unless defined $v;
    my $kind = ref \$v;
    die "$path is not a JSON value (\L$kind\E)\n" unless $kind eq 'SCALAR';
    die "$path is not a JSON value (non-finite number)\n"
      if _is_json_number($v) && !_is_finite($v);
    return $v;
  }
  return $v if $r eq 'JSON::PP::Boolean';    # true / false は共有の不変オブジェクト
  if ($r eq 'SCALAR' && defined $$v && !ref $$v && ($$v eq '0' || $$v eq '1')) {
    return 1 if $check_only;
    my $copy = $$v;                          # \1 / \0 は true / false
    return \$copy;
  }
  if ($r eq 'ARRAY' || $r eq 'HASH') {
    die "$path is not a JSON value (circular reference)\n" if $seen->{refaddr $v};
    local $seen->{refaddr $v} = 1;
    if ($check_only) {
      _json_clone($_, $path, $seen, 1) for $r eq 'ARRAY' ? @$v : values %$v;    # 検証のみ（path は失敗時に作り直す）
      return 1;
    }
    return [map { _json_clone($v->[$_], "${path}[$_]", $seen) } 0 .. $#$v] if $r eq 'ARRAY';
    return {map { ($_ => _json_clone($v->{$_}, "${path}{$_}", $seen)) } sort keys %$v};
  }
  die "$path is not a JSON value ("
    . ($r eq 'SCALAR' ? 'scalar reference other than \\0 or \\1' : $r) . ")\n";
}

1;
__END__

=encoding utf-8

=head1 NAME

ValueObject::JSONRPC - JSON-RPC value objects

=head1 SYNOPSIS

    use ValueObject::JSONRPC;

=head1 DESCRIPTION

Top-level distribution that provides JSON-RPC value objects. Currently
the distribution implements the JSON-RPC `jsonrpc` version value object
as `ValueObject::JSONRPC::Version`.

The distribution implements a small, focused set of immutable value
objects that model the JSON-RPC 2.0 protocol primitives. Each value
object validates its input in the constructor and provides an `equals`
method for comparisons.

Implemented value objects:

- `ValueObject::JSONRPC::Version`
- `ValueObject::JSONRPC::MethodName`
- `ValueObject::JSONRPC::Id`
- `ValueObject::JSONRPC::Params`
- `ValueObject::JSONRPC::Code`
- `ValueObject::JSONRPC::Error`
- `ValueObject::JSONRPC::Result`
- `ValueObject::JSONRPC::Request`, `Notification`, `SuccessResponse`, `ErrorResponse`

L<ValueObject::JSONRPC::Codec> converts JSON text to and from these messages.

SEE ALSO

L<ValueObject::JSONRPC::Version>, L<ValueObject::JSONRPC::MethodName>,
L<ValueObject::JSONRPC::Id>, L<ValueObject::JSONRPC::Params>,
L<ValueObject::JSONRPC::Code>, L<ValueObject::JSONRPC::Error>,
L<ValueObject::JSONRPC::Result>

INSTALLATION

Install prerequisites and run tests locally:

    cpanm -nq --installdeps --with-develop --with-recommends .
    minil test
    # or
    prove -lr t

=head1 VERSION

This document corresponds to distribution version $VERSION.

=head1 LICENSE

Copyright (C) nqounet.

This library is free software; you can redistribute it and/or modify
it under the same terms as Perl itself.

=head1 AUTHOR

nqounet

=cut
