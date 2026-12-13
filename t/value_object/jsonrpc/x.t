use Test2::V0;
use ValueObject::JSONRPC::Params;
use ValueObject::JSONRPC::MethodName;

my $e = dies { ValueObject::JSONRPC::Params->new(value => 1) };
isa_ok $e, ['ValueObject::JSONRPC::X::InvalidParams'];
is $e->to_error->code->value, -32602, 'params -> -32602';
is $e->to_error->data, "$e", 'message kept in data';

$e = dies { ValueObject::JSONRPC::MethodName->new(value => '') };
isa_ok $e, ['ValueObject::JSONRPC::X::InvalidRequest'];
is $e->to_error->code->value, -32600, 'others -> -32600';
is $e->to_error->message, 'Invalid Request';

my $nf = ValueObject::JSONRPC::X::MethodNotFound->new(message => 'rpc.x');
is $nf->to_error->code->value, -32601, 'method not found -> -32601';
is $nf->to_error->message, 'Method not found';

is(ValueObject::JSONRPC::X::ParseError->new(message => 'x')->to_error->code->value, -32700);
done_testing;
