use strict;
use warnings;
use Test2::V0;
use JSON::PP ();

use ValueObject::JSONRPC::Codec;

my $PKG = 'ValueObject::JSONRPC';
my $INF = 9**9**9;
my $NAN = -sin($INF);
my $cyc = [];
push @$cyc, $cyc;

my $code = "${PKG}::Code"->new(value => -32000);
my %make = (
  Result => sub { "${PKG}::Result"->new(value => $_[0]) },
  Params => sub { "${PKG}::Params"->new(value => [$_[0]]) },    # Params は配列 / ハッシュの中身を検査
  Error  => sub { "${PKG}::Error"->new(code => $code, message => 'm', data => $_[0]) },
);

# Result の value、Params の value、Error の data は「任意の JSON 値」
subtest 'values that are not JSON are rejected, also when nested' => sub {
  my @bad = (
    ['code ref',             sub {1}],
    ['nested code ref',      [1, {a => sub {1}}]],
    ['glob ref',             \*STDOUT],
    ['glob',                 *STDOUT],
    ['blessed object',       bless({}, 'Foo')],
    ['nested value object',  [$code]],
    ['circular reference',   $cyc],
    ['scalar ref to string', \'x'],
    ['Inf',                  $INF],
    ['-Inf',                 -$INF],
    ['NaN',                  $NAN],
    ['nested Inf',           {a => [$INF]}],
  );
  for my $class (sort keys %make) {
    for my $b (@bad) {
      my $x = dies { $make{$class}->($b->[1]) };
      ok $x, "$class: $b->[0] rejected";
      my $want = $class eq 'Params' ? 'InvalidParams' : 'InvalidRequest';
      isa_ok $x, ["${PKG}::X::$want"], "$class: $b->[0] -> X::$want";
    }
  }
};

subtest 'JSON values are accepted' => sub {
  for my $class (sort keys %make) {
    for my $v (undef, 0, -1.5, '', 'inf', 'NaN', JSON::PP::true, JSON::PP::false, \1, \0, [], {}, [1, {a => [undef, 'x']}]) {
      ok lives { $make{$class}->($v) }, "$class accepts " . (defined $v ? (ref $v || "'$v'") : 'undef');
    }
  }
  my $shared = [1];
  ok lives { $make{Result}->([$shared, $shared]) }, 'same array twice (not circular)';
};

subtest '\\1 and \\0 are true and false' => sub {
  my $c = ValueObject::JSONRPC::Codec->new;
  my $r = "${PKG}::SuccessResponse"->new(
    id     => "${PKG}::Id"->new(value => 1),
    result => $make{Result}->([\1, \0])
  );
  is $c->encode($r), '{"id":1,"jsonrpc":"2.0","result":[true,false]}';
  ok $make{Result}->(\1)->equals($make{Result}->(JSON::PP::true)), '\1 equals true';
};

subtest 'value objects are immutable' => sub {
  my $in = {list => [1, 2]};
  my $r  = $make{Result}->($in);
  my $p  = "${PKG}::Params"->new(value => $in);
  my $e  = $make{Error}->($in);
  push @{$in->{list}}, 3;
  $in->{new} = sub {1};
  is $_, {list => [1, 2]}, ref($_) . ' unaffected by changes to the input' for $r->value, $p->value, $e->data;

  push @{$r->value->{list}}, 9;
  $p->value->{x} = 1;
  $e->data->{list}[0] = 0;
  is $_, {list => [1, 2]}, 'unaffected by changes to the returned value' for $r->value, $p->value, $e->data;

  like dies { $r->value([1]) }, qr/read-only/, 'Result value is read-only';
  like dies { $p->value([1]) }, qr/read-only/, 'Params value is read-only';
  like dies { $e->data(1) },    qr/read-only/, 'Error data is read-only';
};

subtest 'deeply nested values (JSON::PP decodes up to 512 levels)' => sub {
  my $deep = 1;
  $deep = [$deep] for 1 .. 500;
  my @w;
  local $SIG{__WARN__} = sub { push @w, @_ };
  my $r = $make{Result}->($deep);
  my $v = $r->value;
  $v = $v->[0] for 1 .. 500;
  is $v,  1,  'value survives the copy';
  is \@w, [], 'no deep recursion warnings';
};

subtest 'Id and Code must be finite numbers' => sub {

  # テスト名に値を埋め込まない（数値を文字列化すると JSON::PP も文字列として扱うため）
  for my $case (['Inf', $INF], ['-Inf', -$INF], ['NaN', $NAN]) {
    my ($name, $v) = @$case;
    isa_ok dies { "${PKG}::Id"->new(value => $v) },   ["${PKG}::X::InvalidRequest"], "Id $name";
    isa_ok dies { "${PKG}::Code"->new(value => $v) }, ["${PKG}::X::InvalidRequest"], "Code $name";
  }
  is "${PKG}::Id"->new(value => 'Inf')->value, 'Inf', 'the string "Inf" is a valid id';

  # Perl のバージョンによって inf / Inf と表記が変わるので、メッセージでは揃える
  like dies   { "${PKG}::Id"->new(value => $INF) },   qr/Value "Inf" did not pass/,  'Id message shows Inf';
  like dies   { "${PKG}::Id"->new(value => -$INF) },  qr/Value "-Inf" did not pass/, 'Id message shows -Inf';
  like dies   { "${PKG}::Id"->new(value => $NAN) },   qr/Value "NaN" did not pass/,  'Id message shows NaN';
  like dies   { "${PKG}::Code"->new(value => $INF) }, qr/got 'Inf'/,                 'Code message shows Inf';
  like dies   { "${PKG}::Code"->new(value => $NAN) }, qr/got 'NaN'/,                 'Code message shows NaN';
  isa_ok dies { ValueObject::JSONRPC::Codec->new->decode('{"jsonrpc":"2.0","method":"a","id":1e400}') },
    ["${PKG}::X::InvalidRequest"], 'JSON number overflowing to Inf';
};

subtest 'Error message must be a string' => sub {
  my $E = sub { "${PKG}::Error"->new(code => $code, message => $_[0]) };
  is $E->('')->message,  '',  'empty string';
  is $E->('1')->message, '1', 'numeric-looking string';
  like dies   { $E->(1) },              qr/must be a string/, 'number';
  like dies   { $E->(JSON::PP::true) }, qr/must be a string/, 'boolean';
  like dies   { $E->(*STDOUT) },        qr/must be a string/, 'glob';
  isa_ok dies { ValueObject::JSONRPC::Codec->new->decode('{"jsonrpc":"2.0","error":{"code":1,"message":1},"id":1}') },
    ["${PKG}::X::InvalidRequest"], 'JSON number as message';
};

subtest 'responses reject the other member also with a hashref argument' => sub {
  my $id  = "${PKG}::Id"->new(value => 1);
  my $err = "${PKG}::Error"->new(
    code    => $code,
    message => 'm'
  );
  my $res = $make{Result}->(1);
  my @w;
  local $SIG{__WARN__} = sub { push @w, @_ };
  like dies { "${PKG}::SuccessResponse"->new({id => $id, result => $res, error => $err}) }, qr/MUST NOT include an 'error'/;
  like dies { "${PKG}::ErrorResponse"->new({id => $id, error => $err, result => $res}) },   qr/MUST NOT include a 'result'/;
  ok "${PKG}::SuccessResponse"
    ->new({id => $id, result => $res})->equals("${PKG}::SuccessResponse"->new(id => $id, result => $res)),
    'hashref and list arguments build the same object';
  is \@w, [], 'no warnings';
};

subtest 'equality of composite messages compares JSON values' => sub {
  my %many = map { $_ => $_ } 'a' .. 'j';
  my $S    = sub { "${PKG}::SuccessResponse"->new(id => "${PKG}::Id"->new(value => 1), result => $make{Result}->($_[0])) };
  ok $S->({%many})->equals($S->({%many})), 'hash key order ignored';
  ok !$S->(1)->equals($S->('1')),          '1 vs "1"';
  my $n = 1.5;
  my $s = "$n";
  ok "${PKG}::Params"->new(value => [1.5])->equals("${PKG}::Params"->new(value => [$n])), 'number used as a string';
  ok !"${PKG}::Id"->new(value => 1)->equals("${PKG}::Id"->new(value => '1')), 'Id 1 vs "1"';
  ok !"${PKG}::Id"->new(value => 1)->equals(1),                               'value object is not equal to a raw value';

SKIP: {
    skip 'core booleans need perl 5.36', 1 if $] < 5.036;
    ok "${PKG}::Params"->new(value => [JSON::PP::true])->equals("${PKG}::Params"->new(value => [!!1])),
      'core boolean !!1 equals JSON true';
  }
};

subtest 'encode rejects what is not a message' => sub {
  my $c = ValueObject::JSONRPC::Codec->new;
  like dies { $c->encode(undef) },              qr/^encode: expected a Request/,                'undef';
  like dies { $c->encode({}) },                 qr/^encode: expected a Request/,                'plain hash';
  like dies { $c->encode($make{Result}->(1)) }, qr/^encode: expected a Request/,                'non-message value object';
  like dies { $c->encode([]) },                 qr/^encode: batch MUST NOT be empty/,           'empty batch';
  like dies { $c->encode([[$c->decode('{"jsonrpc":"2.0","method":"a"}')]]) }, qr/in the batch/, 'nested batch';
};

done_testing;
