use strict;
use warnings;
use Test2::V0;
use JSON::PP ();

use ValueObject::JSONRPC::Result;
use ValueObject::JSONRPC::Code;
use ValueObject::JSONRPC::Error;

# Result の value / Error の data は「JSON 値として」比較する
my $R = 'ValueObject::JSONRPC::Result';
sub r { $R->new(value => $_[0]) }

my %many = map { $_ => $_ } 'a' .. 'j';    # キーが多いと Perl のハッシュ順はほぼ毎回変わる

subtest 'Result: hash key order is ignored' => sub {
  for (1 .. 20) {
    ok r({%many})->equals({%many}), 'raw hashref';
    ok r({%many})->equals(r({%many})), 'two objects';
  }
  ok r({a => [1, {%many}]})->equals(r({a => [1, {%many}]})), 'nested';
};

subtest 'Result: numbers, strings and booleans are distinct' => sub {
  ok !r(JSON::PP::true)->equals(r(1)), 'true vs 1 (used to die)';
  ok !r(1)->equals(r(JSON::PP::true)), '1 vs true (used to die)';
  ok !r(1)->equals(r('1')),            '1 vs "1"';
  ok !r([1])->equals(r(['1'])),        '[1] vs ["1"]';
  ok !r(JSON::PP::true)->equals(r(JSON::PP::false)), 'true vs false';
  ok !r(undef)->equals(r('')), 'null vs ""';
  ok !r(0)->equals(r(undef)),  '0 vs null';
};

subtest 'Result: same JSON value is equal regardless of Perl-internal state' => sub {
  my $n = 1.5;
  my $s = "$n";    # 数値を文字列として使っても JSON の値は 1.5 のまま
  ok r($n)->equals(r(1.5)), 'number used as a string';
  ok r(JSON::PP::true)->equals(r(JSON::PP::true)), 'true';
  ok r(undef)->equals(r(undef)), 'null result objects';
  ok !r(undef)->equals(undef), 'undef argument returns false';
  ok r('ok')->equals('ok'),     'raw scalar';
  ok r([1, 2])->equals([1, 2]), 'raw arrayref';
};

subtest 'Error: data compared as JSON' => sub {
  my $code = ValueObject::JSONRPC::Code->new(value => -32000);
  my $E = sub { ValueObject::JSONRPC::Error->new(code => $code, message => 'm', @_) };

  for (1 .. 20) {
    ok $E->(data => {%many})->equals($E->(data => {%many})), 'hash data, key order ignored';
  }
  ok !$E->(data => 1)->equals($E->(data => '1')), '1 vs "1"';
  ok !$E->(data => '')->equals($E->()), '"" vs omitted';
  ok $E->(data => undef)->equals($E->()), 'undef and omitted are both null';
  ok !$E->(data => 1)->equals($E->(data => 2)), 'different data';
  ok !$E->()->equals(ValueObject::JSONRPC::Error->new(code => $code, message => 'x')), 'different message';
  ok !$E->()->equals(undef), 'undef';
  ok !$E->()->equals({}),    'non-object';
};

done_testing;
