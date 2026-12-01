classdef emlEngine < handle
	% Stateful EML parsing, compilation, conversion, and evaluation.
	%
	% The original article "All elementary functions from a single operator" by
	% Andrzej Odrzywołek is available here: <https://arxiv.org/html/2603.21852v2>
	%
	% obj = emlEngine() creates an EML calculation engine and prepares
	% identity patterns for two- and four-button calculators.
	% The result uses base MATLAB double arithmetic. And yes: the result
	% really is generated using only exp(), subtraction, and log()!
	% As a result some corner-case values can return Inf or NaN or similar
	% values: this is simply due to the mathematical identities used.
	%
	% Supported constants and operations in the standard notation:
	%
	% Constant  | Description                        | Value
	% ----------|------------------------------------|---------------------
	% i         | Imaginary unit                     | sqrt(-1)
	% e         | Euler's number                     | 2.718281828459045...
	% phi, φ, ϕ | Golden ratio                       | 1.618033988749895...
	% pi,  π    | Ratio of circumference to diameter | 3.141592653589793...
	% tau, τ    | Ratio of circumference to radius   | 6.283185307179586...
	%
	% Operation                         | Description
	% ----------------------------------|----------------------------------
	% x+y, add(x,y), plus(x,y)          | Addition
	% x-y, sub(x,y), minus(x,y)         | Subtraction
	% x*y, mul(x,y), times(x,y)         | Multiplication
	% x/y, div(x,y), divide(x,y)        | Division
	% x^y, pow(x,y), power(x,y)         | Exponentiation
	% +x,  plus(x), uplus(x)            | Unary plus (leaves x unchanged)
	% -x, minus(x), uminus(x)           | Unary minus
	% exp(x), exponential(x)            | Exponential function (e^x)
	% log(x), ln(x), naturallog(x)      | Natural logarithm
	% sqrt(x)                           | Square root
	% sigmoid(x), logistic(x)           | Logistic sigmoid (1/(1+exp(-x)))
	% sin(x)                            | Sine
	% cos(x)                            | Cosine
	% tan(x)                            | Tangent
	% arcsin(x), asin(x)                | Inverse sine
	% arccos(x), acos(x)                | Inverse cosine
	% arctan(x), atan(x)                | Inverse tangent
	% sinh(x)                           | Hyperbolic sine
	% cosh(x)                           | Hyperbolic cosine
	% tanh(x)                           | Hyperbolic tangent
	% arsinh(x), asinh(x)               | Inverse hyperbolic sine
	% arcosh(x), acosh(x)               | Inverse hyperbolic cosine
	% artanh(x), atanh(x)               | Inverse hyperbolic tangent
	% log(b,x), logbase(b,x)            | Logarithm of x to base b
	% hypot(x,y), hypotenuse(x,y)       | Hypotenuse sqrt(x^2+y^2)
	%
	% Parser methods accept only character vectors for expressions.
	% Standard trees use general mathematical operations listed above;
	% calculator trees use only calculator-specific primitives. Stacks
	% are cell arrays ordered bottom-to-top: stack{1} is the bottom and
	% stack{end} is the top. Binary operations use the preceding entry as
	% the left operand and the top entry as the right operand.
	%
	% Errors are raised as MATLAB errors for callers to catch and present.
	%
	% See Also EML EMLCALCULATOR
	methods
		function obj = emlEngine()
			% Constructs the engine and prepares recognition patterns.
			registry = emlStandardRegistry();
			emlStandardGroups(registry);
			emlIdentityPatterns(false,registry); % two
			emlIdentityPatterns(true,registry); % four
		end
		function tree = emlMakeTree(~,N,operation,varargin)
			% Creates and validates a calculator-primitive expression tree.
			tree = emlNode(operation,varargin{:});
			emlValidateCalcTree(N,tree);
		end
		function tree = emlParseStandard(~,expr,varargin)
			% Parses standard mathematical notation.
			assert(ischar(expr) && isrow(expr),...
				'SC:emlEngine:Standard:InvalidInput',...
				'Standard expression must be a character row vector.');
			tree = emlParseStandardText(expr,emlGetEarly(varargin{:}),emlStandardRegistry());
		end
		function stack = emlParseRPN(~,N,source,varargin)
			% Parses calculator reverse Polish notation.
			assert(ischar(source) && isrow(source),...
				'SC:emlEngine:RPN:InvalidInput',...
				'RPN source must be a character row vector.');
			stack = emlParseCalcRPN(N,source,emlGetEarly(varargin{:}));
		end
		function tree = emlParseParen(~,N,source,varargin)
			% Parses calculator parenthesized notation.
			assert(ischar(source) && isrow(source),...
				'SC:emlEngine:Paren:InvalidInput',...
				'Parenthesized source must be a character row vector.');
			tree = emlParseCalcParen(N,source,emlGetEarly(varargin{:}));
		end
		function tree = emlCompile(~,N,tree,varargin)
			% Compiles a standard tree into the selected number of buttons.
			registry = emlStandardRegistry();
			emlValidateStandardTree(tree,registry);
			tree = emlCompileTree(N,tree,emlGetEarly(varargin{:}),false,registry);
		end
		function tree = emlRecognize(~,N,tree,varargin)
			% Recognises identities and returns a complete standard-expression tree.
			emlValidateCalcTree(N,tree);
			index = emlIndexCalcTree(tree);
			registry = emlStandardRegistry();
			tree = emlRecognizeTree(N,tree,emlGetEarly(varargin{:}),registry,index);
			emlValidateStandardTree(tree,registry);
		end
		function text = emlFormatStack(~,N,stack,kind)
			% Formats calculator stack entries in RPN or parentheses.
			assert(iscell(stack),...
				'SC:emlEngine:Stack:InvalidInput',...
				'Calculator stack must be a cell array.');
			assert(any(strcmp(kind,{'rpn','paren'})),...
				'SC:emlEngine:Format:UnknownKind',...
				'Unknown calculator formatting kind.');
			for kk = 1:numel(stack)
				emlValidateCalcTree(N,stack{kk});
			end
			text = emlFormatCalculatorStack(stack,kind);
		end
		function text = emlFormatStandard(~,tree)
			% Formats a standard expression tree.
			registry = emlStandardRegistry();
			emlValidateStandardTree(tree,registry);
			text = emlInfix(tree,0,0,0,registry);
		end
		function value = emlEvaluate(~,tree)
			% Evaluates a calculator-primitive expression tree.
			value = emlEvalCalc(tree);
		end
	end
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%emlEngine
function out = emlStandardRegistry()
% Definitions of standard-expression syntax.
%
persistent lut
%
if isempty(lut)
	col = {'INPUT','INAST','OUTAST','OUTPUT','NARGS','PRECEDENCE','ASSOCIATIVITY','FUNCTION'};
	tmp = {...
		{'1'}                      , 'one'    , 'one'    , '1'       ,  0, 9,  0, @(~,~,~) emlNode('one');...
		{}                         , 'num'    , 'num'    , ''        , +2, 9,  0, @(N,a,e) emlCalcDecimalText(N,a{2},e);...
		{'i'}                      , 'i'      , 'i'      , 'i'       ,  0, 9,  0, @(N,~,e) emlCalcI(N,e);...
		{'e'}                      , 'e'      , 'e'      , 'e'       ,  0, 9,  0, @(N,~,~) emlCalcExp(N,emlNode('one'));...
		{'phi','φ','ϕ'}            , 'phi'    , 'phi'    , 'phi'     ,  0, 9,  0, @(N,~,e) emlCalcDiv(N,emlCalcAdd(N,emlNode('one'),emlCalcPow(N,emlCalcInt(N,5,e),emlCalcDiv(N,emlNode('one'),emlCalcInt(N,2,e)))),emlCalcInt(N,2,e));...
		{'pi','π'}                 , 'pi'     , 'pi'     , 'pi'      ,  0, 9,  0, @(N,~,e) emlCalcPi(N,e);...
		{'tau','τ'}                , 'tau'    , 'tau'    , 'tau'     ,  0, 9,  0, @(N,~,e) emlCalcMul(N,emlCalcInt(N,2,e),emlCalcPi(N,e));...
		{'+','＋'}                 , 'add'    , 'add'    , '+'       , -2, 1, -1, @(N,a,~) emlCalcAdd(N,a{1},a{2});...
		{'-','−','－'}             , 'sub'    , 'sub'    , '-'       , -2, 1, -1, @(N,a,~) emlCalcSub(N,a{1},a{2});...
		{'*','×','＊'}             , 'mul'    , 'mul'    , '*'       , -2, 2, -1, @(N,a,~) emlCalcMul(N,a{1},a{2});...
		{'/','÷','／'}             , 'div'    , 'div'    , '/'       , -2, 2, -1, @(N,a,~) emlCalcDiv(N,a{1},a{2});...
		{'^','＾','**'}            , 'pow'    , 'pow'    , '^'       , -2, 3, +1, @(N,a,~) emlCalcPow(N,a{1},a{2});...
		{'+','＋'}                 , ''       , ''       , '+'       , -1, 4, +1, @(N,a,~) a{1};...
		{'uplus','positive'}       , ''       , ''       , 'pos'     , +1, 9,  0, @(N,a,~) a{1};...
		{'-','−','－'}             , 'neg'    , 'neg'    , '-'       , -1, 4, +1, @(N,a,~) emlCalcNeg(N,a{1});...
		{'uminus','negative'}      , 'neg'    , ''       , 'neg'     , +1, 9,  0, @(N,a,~) emlCalcNeg(N,a{1});...
		{'add','plus'}             , 'add'    , ''       , 'add'     , +2, 9,  0, @(N,a,~) emlCalcAdd(N,a{1},a{2});...
		{'sub','subtract','minus'} , 'sub'    , ''       , 'sub'     , +2, 9,  0, @(N,a,~) emlCalcSub(N,a{1},a{2});...
		{'mul','multiply','times'} , 'mul'    , ''       , 'mul'     , +2, 9,  0, @(N,a,~) emlCalcMul(N,a{1},a{2});...
		{'div','divide'}           , 'div'    , ''       , 'div'     , +2, 9,  0, @(N,a,~) emlCalcDiv(N,a{1},a{2});...
		{'pow','power'}            , 'pow'    , ''       , 'pow'     , +2, 9,  0, @(N,a,~) emlCalcPow(N,a{1},a{2});...
		{'exp','exponential'}      , 'exp'    , 'exp'    , 'exp'     , +1, 9,  0, @(N,a,~) emlCalcExp(N,a{1});...
		{'log','ln','naturallog'}  , 'log'    , 'log'    , 'ln'      , +1, 9,  0, @(N,a,~) emlCalcLog(N,a{1});...
		{'sqrt','squareroot'}      , 'sqrt'   , 'sqrt'   , 'sqrt'    , +1, 9,  0, @(N,a,e) emlCalcSqrt(N,a{1},e);...
		{'sigmoid','logistic'}     , 'sigmoid', 'sigmoid', 'sigmoid' , +1, 9,  0, @(N,a,~) emlCalcDiv(N,emlNode('one'),emlCalcEML(N,emlCalcNeg(N,a{1}),emlCalcExp(N,emlCalcNeg(N,emlNode('one')))));...
		{'sin'}                    , 'sin'    , 'sin'    , 'sin'     , +1, 9,  0, @(N,a,e) emlCalcSin(N,a{1},e);...
		{'cos'}                    , 'cos'    , 'cos'    , 'cos'     , +1, 9,  0, @(N,a,e) emlCalcCos(N,a{1},e);...
		{'tan'}                    , 'tan'    , 'tan'    , 'tan'     , +1, 9,  0, @(N,a,e) emlCalcDiv(N,emlCalcSin(N,a{1},e),emlCalcCos(N,a{1},e));...
		{'asin','arcsin'}          , 'asin'   , 'asin'   , 'asin'    , +1, 9,  0, @(N,a,e) emlCalcAsin(N,a{1},e);...
		{'acos','arccos'}          , 'acos'   , 'acos'   , 'acos'    , +1, 9,  0, @(N,a,e) emlCalcAcos(N,a{1},e);...
		{'atan','arctan'}          , 'atan'   , 'atan'   , 'atan'    , +1, 9,  0, @(N,a,e) emlCalcAtan(N,a{1},e);...
		{'sinh'}                   , 'sinh'   , 'sinh'   , 'sinh'    , +1, 9,  0, @(N,a,e) emlCalcSinh(N,a{1},e);...
		{'cosh'}                   , 'cosh'   , 'cosh'   , 'cosh'    , +1, 9,  0, @(N,a,e) emlCalcCosh(N,a{1},e);...
		{'tanh'}                   , 'tanh'   , 'tanh'   , 'tanh'    , +1, 9,  0, @(N,a,e) emlCalcTanh(N,a{1},e);...
		{'asinh','arsinh'}         , 'asinh'  , 'asinh'  , 'asinh'   , +1, 9,  0, @(N,a,e) emlCalcAsinh(N,a{1},e);...
		{'acosh','arcosh'}         , 'acosh'  , 'acosh'  , 'acosh'   , +1, 9,  0, @(N,a,e) emlCalcAcosh(N,a{1},e);...
		{'atanh','artanh'}         , 'atanh'  , 'atanh'  , 'atanh'   , +1, 9,  0, @(N,a,e) emlCalcAtanh(N,a{1},e);...
		{'log','logbase'}          , 'logbase', 'logbase', 'log'     , +2, 9,  0, @(N,a,~) emlCalcDiv(N,emlCalcLog(N,a{2}),emlCalcLog(N,a{1}));...
		{'hypot','hypotenuse'}     , 'hypot'  , 'hypot'  , 'hypot'   , +2, 9,  0, @(N,a,e) emlCalcSqrt(N,emlCalcAdd(N,emlCalcMul(N,a{1},a{1}),emlCalcMul(N,a{2},a{2})),e);...
		};
	lut = cell2struct(tmp,col,2);
end
%
out = lut;
%
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%emlStandardRegistry
function node = emlNode(op,varargin)
% Creates one expression-tree node with an operation and child arguments.
node = struct('op',op,'args',{varargin});
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%emlNode
function emlValidateTree(tree)
% Validates the tree structure.
assert(isstruct(tree) && isscalar(tree),...
	'SC:emlEngine:Tree:NotScalarStruct',...
	'The tree node must be a scalar struct.')
assert(isfield(tree,'op') && ischar(tree.op) && isrow(tree.op),...
	'SC:emlEngine:Tree:NotOpCharVec',...
	'The tree must contain an "op" field (a char vector).')
assert(isfield(tree,'args') && iscell(tree.args),...
	'SC:emlEngine:Tree:NotArgsCell',...
	'The tree must contain an "args" field (a cell array).')
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%emlValidateTree
function emlValidateCalcTree(N,tree)
% Verify calculator-tree structure and arity.
%
emlValidateTree(tree)
%
switch tree.op
	case 'one'
		nArg = 0;
	case {'exp','log'}
		nArg = 1;
	case {'eml','sub'}
		nArg = 2;
	otherwise
		error('SC:emlEngine:CalculatorTree:InvalidNode',...
			'Invalid calculator operation "%s".',tree.op);
end
%
assert(numel(tree.args)==nArg, ...
	'SC:emlEngine:CalculatorTree:InvalidArity', ...
	'Unexpected number of arguments for operation "%s".',tree.op);
%
if N % four
	assert(any(strcmp(tree.op,{'one','sub','exp','log'})), ...
		'SC:emlEngine:CalculatorTree:InvalidOperation', ...
		'Operation "%s" is not available in four-button mode.',tree.op);
else % two
	assert(any(strcmp(tree.op,{'one','eml'})), ...
		'SC:emlEngine:CalculatorTree:InvalidOperation', ...
		'Operation "%s" is not available in two-button mode.',tree.op);
end
%
for kk = 1:nArg
	emlValidateCalcTree(N,tree.args{kk});
end
%
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%emlValidateCalcTree
function idx = emlFindStandardInput(registry,input,nargs)
% Find an accepted spelling with the requested syntactic arity.
idx = [];
for ii = 1:numel(registry)
	if registry(ii).NARGS==nargs
		for jj = 1:numel(registry(ii).INPUT)
			if strcmpi(input,registry(ii).INPUT{jj})
				idx = ii;
				return
			end
		end
	end
end
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%emlFindStandardInput
function idx = emlFindStandardOutput(registry,op)
idx = find(strcmp({registry.OUTAST},op),1);
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%emlFindStandardOutput
function emlValidateStandardTree(tree,registry)
% Verify a standard-expression tree recursively.
%
emlValidateTree(tree)
%
idx = emlFindStandardOutput(registry,tree.op);
assert(~isempty(idx),...
	'SC:emlEngine:StandardTree:InvalidNode',...
	'Invalid standard operation "%s".',tree.op);
%
nma = abs(registry(idx).NARGS);
assert(numel(tree.args)==nma,...
	'SC:emlEngine:StandardTree:InvalidArity', ...
	'Unexpected number of arguments for operation "%s".',tree.op);
%
for kk = 1:numel(tree.args)
	arg = tree.args{kk};
	if isstruct(arg)
		emlValidateStandardTree(arg,registry);
	else
		assert(isnumeric(arg) || ischar(arg) || islogical(arg), ...
			'SC:emlEngine:StandardTree:InvalidArgument', ...
			'Invalid standard-tree argument.');
	end
end
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%emlValidateStandardTree
function txt = emlFormatCalculatorStack(inp,kind)
% Formats all calculator stack entries.
%
tmp = cellfun(@(t)emlFormatCalc(t,kind,isscalar(inp)),inp,'UniformOutput',false);
txt = sprintf(' | %s',tmp{:});
txt = txt(4:end);
%
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%emlFormatCalculatorStack
function txt = emlFormatCalc(tree,kind,itop)
% Formats one calculator expression tree.
%
switch tree.op
	case 'one'
		txt = '1';
	case 'eml'
		if strcmp(kind,'rpn')
			fmt = '%s %s EML';
		else
			fmt = 'EML(%s,%s)';
		end
		txt = sprintf(fmt,emlFormatCalc(tree.args{1},kind,false),emlFormatCalc(tree.args{2},kind,false));
	case 'sub'
		if strcmp(kind,'rpn')
			fmt = '%s %s -';
		elseif itop
			fmt = '%s-%s';
		else
			fmt = '(%s-%s)';
		end
		txt = sprintf(fmt,emlFormatCalc(tree.args{1},kind,false),emlFormatCalc(tree.args{2},kind,false));
	case 'exp'
		if strcmp(kind,'rpn')
			fmt = '%s exp';
		else
			fmt = 'exp(%s)';
		end
		txt = sprintf(fmt,emlFormatCalc(tree.args{1},kind,false));
	case 'log'
		if strcmp(kind,'rpn')
			fmt = '%s ln';
		else
			fmt = 'ln(%s)';
		end
		txt = sprintf(fmt,emlFormatCalc(tree.args{1},kind,false));
	otherwise
		error('SC:emlEngine:FormatCalculator:UnexpectedOperation',...
			'Unexpected calculator operation "%s".',tree.op)
end
%
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%emlFormatCalc
function stc = emlParseCalcRPN(N,txt,early)
% Parse the user's RPN into expression trees.
%
emlCheckExit(early);
%
tkn = regexp(txt,'\S+','match');
stc = {};
%
for kk = 1:numel(tkn)
	if ~mod(kk,32)
		emlCheckExit(early);
	end
	%
	opt = tkn{kk};
	%
	if strcmp(opt,'|')
		continue
	elseif strcmp(opt,'1')
		stc{end+1} = emlNode('one'); %#ok<AGROW>
	elseif N % four
		switch lower(opt)
			case {'-','sub'}
				assert(numel(stc)>=2, ...
					'SC:emlEngine:ParseRPN:NotTwoOperandsSubtract', ...
					'Subtraction requires at least two stack operands.');
				b = stc{end};
				a = stc{end-1};
				stc(end) = [];
				stc{end} = emlNode('sub',a,b);
			case 'exp'
				assert(~isempty(stc), ...
					'SC:emlEngine:ParseRPN:NotOneOperandExp', ...
					'Exp requires at least one stack operand.');
				stc{end} = emlNode('exp',stc{end});
			case {'ln','log'}
				assert(~isempty(stc), ...
					'SC:emlEngine:ParseRPN:NotOneOperandLn', ...
					'Ln requires at least one stack operand.');
				stc{end} = emlNode('log',stc{end});
			otherwise
				error('SC:emlEngine:ParseRPN:UnknownToken',...
					'Token "%s" is not available in four-button mode.',opt)
		end
	else % two
		switch upper(opt)
			case 'EML'
				assert(numel(stc)>=2, ...
					'SC:emlEngine:ParseRPN:NotTwoOperandsEML', ...
					'EML requires at least two stack operands.');
				b = stc{end};
				a = stc{end-1};
				stc(end) = [];
				stc{end} = emlNode('eml',a,b);
			otherwise
				error('SC:emlEngine:ParseRPN:UnknownToken',...
					'Token "%s" is not available in two-button mode.',opt)
		end
	end
end
%
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%emlParseCalcRPN
function node = emlParseCalcParen(N,src,early)
% Parses calculator parenthesized notation.
%
emlCheckExit(early);
%
if N % four
	node = emlParseFourReduced(src,early);
else % two
	node = emlParseTwoReduced(src,early);
end
%
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%emlParseCalcParen
function bsc = emlEncodeIndex(idx)
% Encode a positive node index as binary sentinel characters plus terminator.
assert(isnumeric(idx) && isscalar(idx) && isfinite(idx) && idx>=1 && idx==fix(idx) && idx<=flintmax,...
	'SC:emlEngine:EncodeIndex:InvalidIndex',...
	'A sentinel index must be a positive integer exactly representable as double.');
tmp = bitget(uint64(idx),1:64);
bits = char(tmp(1:find(tmp,1,'last')));
bsc = sprintf('%s%c',bits,char(2));
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%emlEncodeIndex
function idx = emlDecodeIndex(bits)
% Decode the captured binary characters of a terminated node sentinel.
assert(ischar(bits) && isrow(bits) && ~isempty(bits),...
	'SC:emlEngine:DecodeIndex:InvalidEncoding',...
	'A node sentinel must contain at least one binary character.');
assert(all(bits==char(0) | bits==char(1)),...
	'SC:emlEngine:DecodeIndex:InvalidEncoding',...
	'A node sentinel may contain only binary characters before its terminator.');
idx = pow2(0:numel(bits)-1)*double(bits(:));
assert(isfinite(idx) && idx>=1 && idx==fix(idx),...
	'SC:emlEngine:DecodeIndex:InvalidEncoding',...
	'A node sentinel must encode a positive integer.');
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%emlDecodeIndex
function node = emlParseTwoReduced(src,early)
% Recognises innermost expressions and builds their tree.
%
emlCheckExit(early);
%
assert(all(src>2),...
	'SC:emlEngine:ParseTwo:ControlChars',...
	'Invalid control character in two-button expression.');
%
rgxOne = '\s*1\s*';
rgxEML = 'EML\s*\(\s*([\x0\x1]+)\x2\s*,\s*([\x0\x1]+)\x2\s*\)';
rgxGrp = '\(\s*([\x0\x1]+)\x2\s*\)';
rgxEnd = '^\s*([\x0\x1]+)\x2\s*$';
reFlag = true;
nodesC = {};
%
while reFlag
	%
	prv = false;
	emlCheckExit(early);
	%
	% Reduce all terminal 1s in one pass.
	[splTxt,matTxt] = regexpi(src,rgxOne,'split','match');
	%
	for kk = 1:numel(matTxt)
		%
		emlCheckExit(early);
		%
		nodesC{end+1} = emlNode('one'); %#ok<AGROW>
		splTxt{2,kk} = emlEncodeIndex(numel(nodesC));
		%
	end
	%
	src = [splTxt{:}];
	prv = prv || numel(matTxt)>0;
	%
	% Reduce all EML expressions whose operands are completed sentinels.
	[splTxt,matTxt,tknAll] = regexpi(src,rgxEML,'split','match','tokens');
	%
	for kk = 1:numel(matTxt)
		%
		emlCheckExit(early);
		%
		tk1 = tknAll{kk};
		idl = emlDecodeIndex(tk1{1});
		idr = emlDecodeIndex(tk1{2});
		%
		assert(idl>=1 && idl<=numel(nodesC),...
			'SC:emlEngine:ParseTwo:LeftIndexOutOfRange',...
			'Index is out of range (left operand).');
		assert(idr>=1 && idr<=numel(nodesC),...
			'SC:emlEngine:ParseTwo:RightIndexOutOfRange',...
			'Index is out of range (right operand).');
		%
		nodesC{end+1} = emlNode('eml',nodesC{idl},nodesC{idr}); %#ok<AGROW>
		splTxt{2,kk} = emlEncodeIndex(numel(nodesC));
		%
	end
	%
	src = [splTxt{:}];
	prv = prv || numel(matTxt);
	%
	% Remove redundant grouping parentheses around completed expressions.
	[splTxt,matTxt,tknAll] = regexpi(src,rgxGrp,'split','match','tokens');
	%
	for kk = 1:numel(matTxt)
		%
		emlCheckExit(early);
		%
		idx = emlDecodeIndex(tknAll{kk}{1});
		assert(idx>=1 && idx<=numel(nodesC),...
			'SC:emlEngine:ParseTwo:GroupIndexOutOfRange',...
			'Node index is out of range (grouping parentheses).');
		%
		splTxt{2,kk} = emlEncodeIndex(idx);
		%
	end
	%
	src = [splTxt{:}];
	reFlag = prv || numel(matTxt);
	%
end
%
% A valid expression must have reduced completely to one known sentinel.
capture = regexp(src,rgxEnd,'tokens','once');
%
if isempty(capture)
    error('SC:emlEngine:ParseTwo:InvalidExpression',...
        'The expression could not be completely parsed.\nRemaining text: "%s"', regexprep(src,'[\x0\x1]+\x2','...'));
end
%
idx = emlDecodeIndex(capture{1});
%
assert(idx>=1 && idx<=numel(nodesC),...
	'SC:emlEngine:ParseTwo:FinalIndexOutOfRange',...
	'Node index is out of range (final reduction).');
%
node = nodesC{idx};
%
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%emlParseTwoReduced
function node = emlParseFourReduced(src,early)
% Recognises innermost expressions and builds their tree.
%
emlCheckExit(early);
%
assert(all(src>2), ...
	'SC:emlEngine:ParseFour:ControlChars',...
	'Invalid control character in four-button expression.');
%
rgxOne = '\s*1\s*';
rgxUna = '(exp|ln|log)\s*\(\s*([\x0\x1]+)\x2\s*\)';
rgxSub = '(?<![\x0\x1])(?<!-\s*)([\x0\x1]+)\x2\s*-\s*([\x0\x1]+)\x2';
rgxGrp = '(?<![A-Za-z]\s*)\(\s*([\x0\x1]+)\x2\s*\)';
rgxEnd = '^\s*([\x0\x1]+)\x2\s*$';
reFlag = true;
nodesC = {};
%
while reFlag
	%
	emlCheckExit(early);
	%
	prv = false;
	%
	% Reduce all terminal 1s in one pass.
	[splTxt,matTxt] = regexpi(src,rgxOne,'split','match');
	%
	for kk = 1:numel(matTxt)
		%
		emlCheckExit(early);
		%
		nodesC{end+1} = emlNode('one'); %#ok<AGROW>
		splTxt{2,kk} = emlEncodeIndex(numel(nodesC));
		%
	end
	%
	src = [splTxt{:}];
	prv = prv || ~isempty(matTxt);
	%
	% Reduce exp, ln, and log expressions whose operands are sentinels.
	[splTxt,matTxt,tknAll] = regexpi(src,rgxUna,'split','match','tokens');
	%
	for kk = 1:numel(matTxt)
		%
		emlCheckExit(early);
		%
		tk1 = tknAll{kk};
		idx = emlDecodeIndex(tk1{2});
		%
		assert(idx>=1 && idx<=numel(nodesC),...
			'SC:emlEngine:ParseFour:UnaryIndexOutOfRange',...
			'Index is out of range (unary operator).');
		%
		if strcmpi(tk1{1},'exp')
			op = 'exp';
		else % ln & log
			op = 'log';
		end
		%
		nodesC{end+1} = emlNode(op,nodesC{idx}); %#ok<AGROW>
		splTxt{2,kk} = emlEncodeIndex(numel(nodesC));
		%
	end
	%
	src = [splTxt{:}];
	prv = prv || ~isempty(matTxt);
	%
	% Reduce parenthesised subtraction whose operands are sentinels.
	[splTxt,matTxt,tknAll] = regexpi(src,rgxSub,'split','match','tokens');
	%
	for kk = 1:numel(matTxt)
		%
		emlCheckExit(early);
		%
		tk1 = tknAll{kk};
		idl = emlDecodeIndex(tk1{1});
		idr = emlDecodeIndex(tk1{2});
		%
		assert(idl>=1 && idl<=numel(nodesC),...
			'SC:emlEngine:ParseFour:LeftIndexOutOfRange',...
			'Index is out of range (left operand).');
		assert(idr>=1 && idr<=numel(nodesC),...
			'SC:emlEngine:ParseFour:RightIndexOutOfRange',...
			'Index is out of range (right operand).');
		%
		nodesC{end+1} = emlNode('sub',nodesC{idl},nodesC{idr}); %#ok<AGROW>
		splTxt{2,kk} = emlEncodeIndex(numel(nodesC));
		%
	end
	%
	src = [splTxt{:}];
	prv = prv || ~isempty(matTxt);
	%
	% Remove redundant grouping parentheses around completed expressions.
	[splTxt,matTxt,tknAll] = regexpi(src,rgxGrp,'split','match','tokens');
	%
	for kk = 1:numel(matTxt)
		%
		emlCheckExit(early);
		%
		tk1 = tknAll{kk};
		idx = emlDecodeIndex(tk1{1});
		%
		assert(idx>=1 && idx<=numel(nodesC),...
			'SC:emlEngine:ParseFour:GroupIndexOutOfRange',...
			'Node index is out of range (grouping parentheses).');
		%
		splTxt{2,kk} = emlEncodeIndex(idx);
		%
	end
	%
	src = [splTxt{:}];
	reFlag = prv || ~isempty(matTxt);
	%
end
%
% A valid expression must have reduced completely to one known sentinel.
capture = regexp(src,rgxEnd,'tokens','once');
%
if isempty(capture)
    error('SC:emlEngine:ParseFour:InvalidExpression',...
        'The expression could not be completely parsed.\nRemaining text: "%s"',regexprep(src,'[\x0\x1]+\x2','...'));
end
%
idx = emlDecodeIndex(capture{1});
%
assert(idx>=1 && idx<=numel(nodesC),...
	'SC:emlEngine:ParseFour:FinalIndexOutOfRange',...
	'Node index is out of range (final reduction).');
%
node = nodesC{idx};
%
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%emlParseFourReduced
function tree = emlParseStandardText(src,early,registry)
% Parse standard notation by iterative registry-driven regexp reductions.
%
emlCheckExit(early);
%
assert(all(src>2), ...
	'SC:emlEngine:Standard:ControlChars', ...
	'Standard expressions cannot contain reserved control characters 0, 1, or 2.');
%
grp = emlStandardGroups(registry);
nodesC = {};
%
% Numeric literals are handled separately from registry-defined constants.
rgxNum = '\s*((\d+\.?\d*|\.\d+)([eE][+-]?\d+)?)\s*';
rgxGrp = '(?<!\w\s*)\s*\(([\x0\x1]+)\x02\)\s*';
rgxEnd = '^\s*([\x0\x1]+)\x02\s*$';
reFlag = true;
%
while reFlag
	emlCheckExit(early);
	prv = false;
	%
	[src,nodesC,tf] = emlReduceStandard(src,rgxNum,'number',nodesC,registry,[],early);
	prv = prv || tf;
	[src,nodesC,tf] = emlReduceStandard(src,grp(1).PATTERN,'constant',nodesC,registry,grp(1),early);
	prv = prv || tf;
	%
	% Prefix signs have lower precedence than exponentiation on their right.
	% The lookahead in GROUP(4) defers a sign when its operand is a power base.
	[src,nodesC,tf] = emlReduceStandard(src,grp(4).PATTERN,'prefix',nodesC,registry,grp(4),early);
	prv = prv || tf;
	[src,nodesC,tf] = emlReduceStandard(src,grp(5).PATTERN,'binary',nodesC,registry,grp(5),early);
	prv = prv || tf;
	[src,nodesC,tf] = emlReduceStandard(src,grp(6).PATTERN,'binary',nodesC,registry,grp(6),early,1);
	prv = prv || tf;
	[src,nodesC,tf] = emlReduceStandard(src,grp(7).PATTERN,'binary',nodesC,registry,grp(7),early,1);
	prv = prv || tf;
	%
	% Reduce named calls after their complete argument expressions have
	% been reduced. This also handles whitespace before the opening parenthesis.
	[src,nodesC,tf] = emlReduceStandard(src,grp(2).PATTERN,'unary-function',nodesC,registry,grp(2),early);
	prv = prv || tf;
	[src,nodesC,tf] = emlReduceStandard(src,grp(3).PATTERN,'binary-function',nodesC,registry,grp(3),early);
	prv = prv || tf;
	%
	% Only plain grouping parentheses may disappear. A preceding identifier
	% means these parentheses belong to a named function call.
	[splTxt,matTxt,tknAll] = regexpi(src,rgxGrp,'split','match','tokens');
	%
	for kk = 1:numel(matTxt)
		emlCheckExit(early);
		idx = emlDecodeIndex(tknAll{kk}{1});
		assert(idx>=1 && idx<=numel(nodesC), ...
			'SC:emlEngine:Standard:GroupIndexOutOfRange', ...
			'Node index is out of range (grouping parentheses).');
		splTxt{2,kk} = emlEncodeIndex(idx);
	end
	%
	src = [splTxt{:}];
	prv = prv || ~isempty(matTxt);
	%
	reFlag = prv;
end

capture = regexp(src,rgxEnd,'tokens','once');
assert(~isempty(capture), ...
	'SC:emlEngine:Standard:InvalidExpression', ...
	'The expression could not be completely parsed. Remaining text: "%s".',src);
idx = emlDecodeIndex(capture{1});
assert(idx>=1 && idx<=numel(nodesC), ...
	'SC:emlEngine:Standard:FinalIndexOutOfRange', ...
	'Node index is out of range (final reduction).');
tree = nodesC{idx};
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%emlParseStandardText
function grp = emlStandardGroups(registry)
% Cache seven registry-derived groups used by the standard-expression parser.
% GRP is a 1-by-7 struct array: constants, unary functions, binary
% functions, prefix operators, powers, products/quotients, sums/differences.
persistent cache
%
if ~isempty(cache)
	grp = cache;
	return
end
%
% Copy registry columns into ordinary arrays before iterating. This avoids
% chained struct-field references in loop bounds.
%
regInp = {registry.INPUT};
regNarg = [registry.NARGS];
regPrec = [registry.PRECEDENCE];
%
selector = { ...
	regNarg==0, ...
	regNarg==1, ...
	regNarg==2, ...
	regNarg==-1, ...
	regNarg==-2 & regPrec==3, ...
	regNarg==-2 & regPrec==2, ...
	regNarg==-2 & regPrec==1 };
%
kind = {'constant','unary-function','binary-function','prefix','power','product','sum'};
grp = repmat(struct('INPUT',{{}},'INDEX',[],'PATTERN','','KIND',''),1,7);
%
for gg = 1:7
	inputs = {};
	indices = [];
	for ii = find(selector{gg})
		inp = regInp{ii};
		for jj = 1:length(inp)
			zz = inp{jj};
			if ~any(strcmpi(zz,inputs))
				inputs{end+1} = zz; %#ok<AGROW>
				indices(end+1) = ii; %#ok<AGROW>
			end
		end
	end
	% Longest operator names first, with the registry order retained for ties.
	[~,ord] = sort(cellfun('prodofsize',inputs),'descend');
	inputs = inputs(ord);
	indices = indices(ord);
	grp(gg).INPUT = inputs;
	grp(gg).INDEX = indices;
	grp(gg).KIND = kind{gg};
	if isempty(inputs)
		grp(gg).PATTERN = '(?!)';
		continue
	end
	%
	tmp = regexptranslate('escape',inputs);
	alt = sprintf('|%s',tmp{:});
	alt = alt(2:end);
	%
	switch gg
		case 1
			grp(gg).PATTERN = ['\s*(?<!\w)(',alt,')(?!\w)\s*'];
		case 2
			grp(gg).PATTERN = ['\s*(?<!\w)(',alt,')\s*\(([\x0\x1]+)\x02\)\s*'];
		case 3
			grp(gg).PATTERN = ['\s*(?<!\w)(',alt,')\s*\(([\x0\x1]+)\x02,([\x0\x1]+)\x02\)\s*'];
		case 4
			% Require the complete sentinel before testing for a power operator.
			pwr = emlStandardAlternatives(registry,selector{5});
			grp(gg).PATTERN = ['(?<![\x0\x1\x02])(',alt,')([\x0\x1]+)\x02(?![\x0\x1])(?!',pwr,')'];
		case 5
			% The rightmost power is reduced first; the sentinel-boundary guard
			% prevents the right operand from backtracking to a partial index.
			grp(gg).PATTERN = ['([\x0\x1]+)\x02(',alt,')([\x0\x1]+)\x02(?![\x0\x1])(?!',alt,')'];
		otherwise
			grp(gg).PATTERN = ['([\x0\x1]+)\x02(',alt,')([\x0\x1]+)\x02'];
	end
end
cache = grp;
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%emlStandardGroups
function alt = emlStandardAlternatives(registry,selector)
% Return escaped registry spellings in longest-first order.
%
inputs = {};
regInp = {registry.INPUT};
for ii = find(selector)
	inp = regInp{ii};
	for jj = 1:length(inp)
		zz = inp{jj};
		if ~any(strcmpi(zz,inputs))
			inputs{end+1} = zz; %#ok<AGROW>
		end
	end
end
%
[~,ord] = sort(cellfun('prodofsize',inputs),'descend');
tmp = regexptranslate('escape',inputs(ord));
alt = sprintf('|%s',tmp{:});
alt = sprintf('(%s)',alt(2:end));
%
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%emlStandardAlternatives
function [src,nodesC,changed] = emlReduceStandard(src,pattern,mode,nodesC,registry,group,early,maxMatch)
% Apply a regexp reduction pass and replace selected matches with sentinels.
%
if nargin<8
	maxMatch = Inf;
end
[splTxt,matTxt,tknAll] = regexpi(src,pattern,'split','match','tokens');
if maxMatch==1 && ~isempty(matTxt)
	% Preserve the untouched suffix verbatim when reducing one operator.
	[matSt,matEn] = regexp(src,pattern,'start','end','once');
	splTxt = {src(1:matSt-1),'',src(matEn+1:end)};
	matTxt = matTxt(1);
	tknAll = tknAll(1);
end
%
changed = ~isempty(matTxt);
%
for kk = 1:numel(matTxt)
	%
	emlCheckExit(early);
	tknVec = tknAll{kk};
	%
	switch mode
		case 'number'
			%
			txt = tknVec{1};
			%
			if strcmp(txt,'1')
				idx = emlFindStandardInput(registry,'1',0);
				node = emlNode(registry(idx).INAST);
			else
				value = str2double(txt);
				assert(~isnan(value), ...
					'SC:emlEngine:Standard:InvalidNumber', ...
					'Invalid numeric literal "%s".',txt);
				node = emlNode('num',value,txt);
			end
			%
			nodesC{end+1} = node; %#ok<AGROW>
			newIdx = numel(nodesC);
			%
		otherwise
			%
			if strcmp(mode,'binary')
				spelling = tknVec{2};
			else
				spelling = tknVec{1};
			end
			%
			idq = find(strcmpi(spelling,group.INPUT),1);
			assert(~isempty(idq),...
				'SC:emlEngine:Standard:RegistryMapping',...
				'Could not map registry spelling "%s".',spelling);
			idx = group.INDEX(idq);
			%
			switch mode
				case 'constant'
					node = emlNode(registry(idx).INAST);
				case 'unary-function'
					arg = emlDecodeIndex(tknVec{2});
					assert(arg>=1 && arg<=numel(nodesC),...
						'SC:emlEngine:Standard:UnaryIndexOutOfRange',...
						'Node index is out of range (unary function).');
					node = emlNode(registry(idx).INAST,nodesC{arg});
				case 'binary-function'
					lhs = emlDecodeIndex(tknVec{2});
					rhs = emlDecodeIndex(tknVec{3});
					assert(lhs>=1 && lhs<=numel(nodesC) && rhs>=1 && rhs<=numel(nodesC),...
						'SC:emlEngine:Standard:BinaryIndexOutOfRange',...
						'Node index is out of range (binary function).');
					node = emlNode(registry(idx).INAST,nodesC{lhs},nodesC{rhs});
				case 'prefix'
					arg = emlDecodeIndex(tknVec{2});
					assert(arg>=1 && arg<=numel(nodesC),...
						'SC:emlEngine:Standard:PrefixIndexOutOfRange',...
						'Node index is out of range (prefix operator).');
					if isempty(registry(idx).INAST)
						newIdx = arg;
						splTxt{2,kk} = emlEncodeIndex(newIdx);
						continue
					end
					node = emlNode(registry(idx).INAST,nodesC{arg});
				otherwise % binary infix operator
					lhs = emlDecodeIndex(tknVec{1});
					rhs = emlDecodeIndex(tknVec{3});
					assert(lhs>=1 && lhs<=numel(nodesC) && rhs>=1 && rhs<=numel(nodesC),...
						'SC:emlEngine:Standard:BinaryIndexOutOfRange',...
						'Node index is out of range (binary operator).');
					node = emlNode(registry(idx).INAST,nodesC{lhs},nodesC{rhs});
			end
			%
			nodesC{end+1} = node; %#ok<AGROW>
			newIdx = numel(nodesC);
	end
	%
	splTxt{2,kk} = emlEncodeIndex(newIdx);
end
%
src = [splTxt{:}];
%
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%emlReduceStandard
function tree = emlCompileTree(N,tree,early,allowPlace,registry)
% Compile standard-expression trees through registry function handles.
%
emlCheckExit(early);
%
if strcmp(tree.op,'placeholder')
	assert(allowPlace, ...
		'SC:emlEngine:Compile:PatternPlaceholder', ...
		'Pattern placeholders are not expression nodes.');
	return
end
%
idx = emlFindStandardOutput(registry,tree.op);
%
if isempty(idx)
	error('SC:emlEngine:Compile:NoImplementation','No calculator implementation is registered for "%s".',tree.op);
end
%
tmp = cell(1,numel(tree.args));
%
for kk = 1:numel(tmp)
	if isstruct(tree.args{kk})
		tmp{kk} = emlCompileTree(N,tree.args{kk},early,allowPlace,registry);
	else
		tmp{kk} = tree.args{kk};
	end
end
%
tree = registry(idx).FUNCTION(N,tmp,early);
%
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%emlCompileTree
function out = emlCalcExp(N,ar1) % exp(ar1).
if N % four
	out = emlNode('exp',ar1);
else % two
	out = emlNode('eml',ar1,emlNode('one'));
end
end
function out = emlCalcLog(N,ar1) % log(ar1).
if N % four
	out = emlNode('log',ar1);
else % two
	out = emlNode('eml',emlNode('one'),emlCalcExp(N,emlNode('eml',emlNode('one'),ar1)));
end
end
function out = emlCalcSub(N,ar1,ar2) % ar1-ar2.
if N % four
	out = emlNode('sub',ar1,ar2);
else % two
	out = emlNode('eml',emlCalcLog(N,ar1),emlCalcExp(N,ar2));
end
end
function out = emlCalcEML(N,ar1,ar2) % exp(ar1)-log(ar2).
if N % four
	out = emlNode('sub',emlNode('exp',ar1),emlNode('log',ar2));
else % two
	out = emlNode('eml',ar1,ar2);
end
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
function out = emlCalcZero(N) % log(1).
out = emlCalcLog(N,emlNode('one'));
end
function out = emlCalcNeg(N,ar1) % 0-ar1.
out = emlCalcSub(N,emlCalcZero(N),ar1);
end
function out = emlCalcAdd(N,ar1,ar2) % ar1+ar2.
out = emlCalcSub(N,ar1,emlCalcNeg(N,ar2));
end
function out = emlCalcMul(N,ar1,ar2) % ar1*ar2.
out = emlCalcExp(N,emlCalcAdd(N,emlCalcLog(N,ar1),emlCalcLog(N,ar2)));
end
function out = emlCalcDiv(N,ar1,ar2) % ar1/ar2.
out = emlCalcExp(N,emlCalcSub(N,emlCalcLog(N,ar1),emlCalcLog(N,ar2)));
end
function out = emlCalcPow(N,ar1,ar2) % ar1^ar2.
out = emlCalcExp(N,emlCalcMul(N,ar2,emlCalcLog(N,ar1)));
end
function out = emlCalcSqrt(N,ar1,early) % sqrt(ar1).
out = emlCalcExp(N,emlCalcDiv(N,emlCalcLog(N,ar1),emlCalcInt(N,2,early)));
end
function out = emlCalcI(N,early) % sqrt(-1).
out = emlCalcExp(N,emlCalcDiv(N,emlCalcLog(N,emlCalcNeg(N,emlNode('one'))),emlCalcInt(N,2,early)));
end
function out = emlCalcPi(N,early) % sqrt(-log(-1)^2).
out = emlCalcSqrt(N,emlCalcNeg(N,emlCalcMul(N,emlCalcLog(N,emlCalcNeg(N,emlNode('one'))),emlCalcLog(N,emlCalcNeg(N,emlNode('one'))))),early);
end
function out = emlCalcAcosh(N,ar1,early) % log(ar1+sqrt(ar1+1)*sqrt(ar1-1)) = acosh(ar1).
one = emlNode('one');
out = emlCalcLog(N,emlCalcAdd(N,ar1,emlCalcMul(N,emlCalcSqrt(N,emlCalcAdd(N,ar1,one),early),emlCalcSqrt(N,emlCalcSub(N,ar1,one),early))));
end
function out = emlCalcAsinh(N,ar1,early) % log(ar1+sqrt(1+ar1^2)) = asinh(ar1).
out = emlCalcLog(N,emlCalcAdd(N,ar1,emlCalcSqrt(N,emlCalcAdd(N,emlNode('one'),emlCalcMul(N,ar1,ar1)),early)));
end
function out = emlCalcCosh(N,ar1,early) % (exp(ar1)+exp(-ar1))/2 = cosh(ar1).
out = emlCalcDiv(N,emlCalcAdd(N,emlCalcExp(N,ar1),emlCalcExp(N,emlCalcNeg(N,ar1))),emlCalcInt(N,2,early));
end
function out = emlCalcSinh(N,ar1,early) % (exp(ar1)-exp(-ar1))/2 = sinh(ar1).
% Scale each exponential by 1/2 before subtraction. This avoids taking
% log(0) when ar1 is zero in the two-button implementation.
hln = emlCalcLog(N,emlCalcInt(N,2,early));
out = emlCalcSub(N,emlCalcExp(N,emlCalcSub(N,ar1,hln)),emlCalcExp(N,emlCalcSub(N,emlCalcNeg(N,ar1),hln)));
end
function out = emlCalcTanh(N,ar1,early) % sinh(ar1)/cosh(ar1) = tanh(ar1).
% This direct ratio can become Inf/Inf (NaN) when either hyperbolic term
% overflows. A uniformly stable alternative needs a sign-dependent branch,
% which is not expressible with the available calculator primitives.
out = emlCalcDiv(N,emlCalcSinh(N,ar1,early),emlCalcCosh(N,ar1,early));
end
function out = emlCalcCos(N,ar1,early) % (exp(i*ar1)+exp(-i*ar1))/2 = cos(ar1).
ari = emlCalcMul(N,emlCalcI(N,early),ar1);
out = emlCalcDiv(N,emlCalcAdd(N,emlCalcExp(N,ari),emlCalcExp(N,emlCalcNeg(N,ari))),emlCalcInt(N,2,early));
end
function out = emlCalcSin(N,ar1,early) % (exp(i*ar1)-exp(-i*ar1))/(2*i) = sin(ar1).
ari = emlCalcMul(N,emlCalcI(N,early),ar1);
out = emlCalcMul(N,emlCalcDiv(N,emlCalcNeg(N,emlCalcI(N,early)),emlCalcInt(N,2,early)),emlCalcSub(N,emlCalcExp(N,ari),emlCalcExp(N,emlCalcNeg(N,ari))));
end
function out = emlCalcAsin(N,ar1,early) % -i*log(sqrt(1-ar1^2)+i*ar1) = asin(ar1).
out = emlCalcMul(N,emlCalcNeg(N,emlCalcI(N,early)),emlCalcLog(N,emlCalcAdd(N,emlCalcSqrt(N,emlCalcSub(N,emlNode('one'),emlCalcMul(N,ar1,ar1)),early),emlCalcMul(N,emlCalcI(N,early),ar1))));
end
function out = emlCalcAcos(N,ar1,early) % -i*log(ar1+i*sqrt(1-ar1^2)) = acos(ar1).
out = emlCalcMul(N,emlCalcNeg(N,emlCalcI(N,early)),emlCalcLog(N,emlCalcAdd(N,ar1,emlCalcMul(N,emlCalcI(N,early),emlCalcSqrt(N,emlCalcSub(N,emlNode('one'),emlCalcMul(N,ar1,ar1)),early)))));
end
function out = emlCalcAtanh(N,ar1,early) % (log(1+ar1)-log(1-ar1))/2 = atanh(ar1).
one = emlNode('one');
out = emlCalcDiv(N,emlCalcSub(N,emlCalcLog(N,emlCalcAdd(N,one,ar1)),emlCalcLog(N,emlCalcSub(N,one,ar1))),emlCalcInt(N,2,early));
end
function out = emlCalcAtan(N,ar1,early) % -i/2*log((1+i*ar1)/(1-i*ar1)) = atan(ar1).
one = emlNode('one');
ari = emlCalcMul(N,emlCalcI(N,early),ar1);
out = emlCalcMul(N,emlCalcDiv(N,emlCalcNeg(N,emlCalcI(N,early)),emlCalcInt(N,2,early)),emlCalcLog(N,emlCalcDiv(N,emlCalcAdd(N,one,ari),emlCalcSub(N,one,ari))));
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
function tf = emlContainsPlaceholder(tree)
% True when a compiler-pattern tree contains an unresolved argument.
tf = strcmp(tree.op,'placeholder');
for kk = 1:numel(tree.args)
	if isstruct(tree.args{kk}) && emlContainsPlaceholder(tree.args{kk})
		tf = true;
		return
	end
end
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%emlContainsPlaceholder
function out = emlCalcDecimalText(N,txt,early)
% Compile a finite decimal token from its character representation.
%
emlCheckExit(early);
%
tkn = regexp(txt,'^\s*([+-]?)(\d*)(\.?\d*)([eE][+-]?\d+)?\s*$','tokens','once');
assert(~isempty(tkn),...
	'SC:emlEngine:Compile:InvalidDecimal',...
	'Invalid decimal token "%s".',txt);
%
ipt = tkn{2};
fpt = tkn{3};
ext = tkn{4};
%
if ~isempty(fpt)
	fpt(1) = [];
end
if ~isempty(ext)
	ext(1) = [];
end
%
assert(~(isempty(ipt) && isempty(fpt)),...
	'SC:emlEngine:Compile:InvalidDecimal',...
	'Invalid decimal token "%s".',txt);
%
if isempty(ipt)
	ipt = '0';
end
%
digits = regexprep([ipt,fpt],'^0+','');
%
if isempty(digits)
	out = emlCalcZero(N);
	return
end
%
out = emlDecimalDigitsTree(N,digits,early);
%
scale = numel(fpt);
%
if ~isempty(ext)
	exn = str2double(ext);
	assert(isfinite(exn) && exn==fix(exn),...
		'SC:emlEngine:CalcDecimal:InvalidExponent',...
		'Decimal exponent "%s" is not a finite integer.',ext);
	scale = scale-exn;
end
%
if scale>0
	out = emlCalcDiv(N,out,emlCalcPow(N,emlCalcInt(N,10,early),emlCalcInt(N,scale,early)));
elseif scale<0
	out = emlCalcMul(N,out,emlCalcPow(N,emlCalcInt(N,10,early),emlCalcInt(N,-scale,early)));
end
%
if strcmp(tkn{1},'-')
	out = emlCalcNeg(N,out);
end
%
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%emlCalcDecimalText
function out = emlDecimalDigitsTree(N,dgt,early)
% Balanced base-10 construction gives logarithmic recursion depth in digits.
%
emlCheckExit(early);
%
nmd = numel(dgt);
%
if nmd<=9
	val = 0;
	for kk = 1:nmd
		val = 10*val+(double(dgt(kk))-48);
	end
	out = emlCalcInt(N,val,early);
	return
end
%
midpoint = floor(nmd/2);
left  = emlDecimalDigitsTree(N,dgt(1:midpoint),early);
right = emlDecimalDigitsTree(N,dgt(midpoint+1:end),early);
pow10 = emlCalcPow(N,emlCalcInt(N,10,early),emlCalcInt(N,nmd-midpoint,early));
%
out = emlCalcAdd(N,emlCalcMul(N,left,pow10),right);
%
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%emlDecimalDigitsTree
function out = emlCalcInt(N,val,early)
% Build integer, rational, and decimal values from calculator primitives.
%
emlCheckExit(early);
%
assert(isnumeric(val) && isscalar(val) && isfinite(val) && val==fix(val) && abs(val)<=flintmax,...
	'SC:emlEngine:CalcInt:ValueOutOfRange',...
	'Value is outside the exactly representable MATLAB double integer range.');
%
if val==0
	out = emlCalcZero(N);
	return
end
%
negative = val<0;
if negative
	val = -val;
end
%
% Binary expansion (reference compiler construction); logarithmic loop count.
acc = [];
one = emlNode('one');
itr = 0;
%
while val>0
	itr = itr+1;
	if ~mod(itr,8)
		emlCheckExit(early);
	end
	if mod(val,2)
		if isempty(acc)
			acc = one;
		else
			acc = emlCalcAdd(N,acc,one);
		end
	end
	val = floor(val/2);
	if val>0
		one = emlCalcAdd(N,one,one);
	end
end
out = acc;
if negative
	out = emlCalcNeg(N,out);
end
%
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%emlCalcInt
function index = emlIndexCalcTree(tree)
% Build an immutable, bottom-up index of a validated calculator tree.
%
% Node indices are assigned in preorder (root first). Each node stores the
% indices of its direct children, its parent, subtree size, and subtree depth.
% The postorder vector lists every node after all its descendants, so a
% single forward pass over it is sufficient for bottom-up recognition.
%
blank = struct('op','','children',zeros(1,0),'parent',0,...
	'subtreeSize',0,'subtreeDepth',0);
nodes = repmat(blank,0,1);
postorder = zeros(1,0);
[nodes,postorder,root] = emlIndexCalcNode(tree,0,nodes,postorder);
index = struct('nodes',nodes,'root',root,...
	'preorder',1:numel(nodes),'postorder',postorder);
%
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%emlIndexCalcTree
function [nodes,postorder,idx] = emlIndexCalcNode(tree,parent,nodes,postorder)
% Recursive worker for emlIndexCalcTree; preserves the source tree.
%
idx = numel(nodes)+1;
node = struct('op',tree.op,'children',zeros(1,numel(tree.args)),...
	'parent',parent,'subtreeSize',1,'subtreeDepth',1);
nodes(idx,1) = node;
%
for kk = 1:numel(tree.args)
	assert(isstruct(tree.args{kk}) && isscalar(tree.args{kk}),...
		'SC:emlEngine:Index:InvalidChild',...
		'Calculator tree arguments must be scalar child nodes.');
	[nodes,postorder,child] = emlIndexCalcNode(...
		tree.args{kk},idx,nodes,postorder);
	nodes(idx).children(kk) = child;
	nodes(idx).subtreeSize = nodes(idx).subtreeSize+nodes(child).subtreeSize;
	nodes(idx).subtreeDepth = max(nodes(idx).subtreeDepth,...
		1+nodes(child).subtreeDepth);
end
%
postorder(end+1) = idx;
%
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%emlIndexCalcNode
function out = emlRecognizeTree(N,tree,early,registry,index)
% Recognise every indexed calculator subtree once, in bottom-up order.
%
% Pattern matching always uses INDEX, which describes the unchanged source
% calculator tree. Captured arguments are replaced only when constructing a
% standard-expression candidate, using results already stored in RECOGNISED.
%
emlCheckExit(early);
%
if nargin<5 || isempty(index)
	index = emlIndexCalcTree(tree);
end
%
[~,~,~,~,catalogue,lookup] = emlIdentityPatterns(N,registry);
nNode = numel(index.nodes);
recognised = cell(1,nNode);
%
for kk = 1:numel(index.postorder)
	emlCheckExit(early);
	nodeIndex = index.postorder(kk);
	node = index.nodes(nodeIndex);
	nArg = numel(node.children);
	%
	% Find only patterns with the same fixed root operation and arity.
	bucket = emlFindPatternBucket(lookup,node.op,nArg);
	best = [];
	bestCalculatorNodes = -Inf;
	bestStandardNodes = Inf;
	bestTextLength = Inf;
	bestCatalogueIndex = Inf;
	%
	if ~isempty(bucket)
		entries = lookup(bucket).entries;
		for jjEntry = 1:numel(entries)
			emlCheckExit(early);
			catIndex = entries(jjEntry);
			%
			% Do not stop based on catalogue order: implementation size is
			% the primary ranking criterion, and is independent of AST size.
			need = catalogue(catIndex).argumentCount;
			captures = cell(1,0);
			[matched,captures] = emlMatchIndexedPattern(...
				catalogue(catIndex).pattern,index,nodeIndex,captures);
			if ~matched
				continue
			end
			%
			if need>0 && (numel(captures)<need || ...
					any(cellfun('isempty',captures(1:need))))
				continue
			end
			%
			% Every capture is a strict descendant of this node, so its
			% bottom-up recognition result is already available.
			args = cell(1,need);
			valid = true;
			for jj = 1:need
				capturedIndex = captures{jj};
				if isempty(capturedIndex) || capturedIndex<1 || ...
						capturedIndex>nNode || isempty(recognised{capturedIndex})
					valid = false;
					break
				end
				args{jj} = recognised{capturedIndex};
			end
			if ~valid
				continue
			end
			%
			candidate = emlNode(catalogue(catIndex).operation,args{:});
			[candidateNodes,~] = emlStandardTreeSize(candidate);
			candidateText = emlInfix(candidate,0,0,0,registry);
			candidateTextLength = numel(candidateText);
			candidateCalculatorNodes = catalogue(catIndex).calculatorNodeCount;
			%
			% Greedy lexicographic ranking:
			%   1. largest fixed calculator implementation;
			%   2. fewest nodes in the resulting standard expression;
			%   3. shortest fully formatted standard expression;
			%   4. earliest deterministic catalogue entry.
			better = candidateCalculatorNodes>bestCalculatorNodes || ...
				(candidateCalculatorNodes==bestCalculatorNodes && ...
				candidateNodes<bestStandardNodes) || ...
				(candidateCalculatorNodes==bestCalculatorNodes && ...
				candidateNodes==bestStandardNodes && ...
				candidateTextLength<bestTextLength) || ...
				(candidateCalculatorNodes==bestCalculatorNodes && ...
				candidateNodes==bestStandardNodes && ...
				candidateTextLength==bestTextLength && ...
				catIndex<bestCatalogueIndex);
			if better
				best = candidate;
				bestCalculatorNodes = candidateCalculatorNodes;
				bestStandardNodes = candidateNodes;
				bestTextLength = candidateTextLength;
				bestCatalogueIndex = catIndex;
			end
		end
	end
	%
	% A successful identity takes precedence over retaining the calculator
	% primitive. Otherwise preserve this node, using recognised children.
	if ~isempty(best)
		recognised{nodeIndex} = best;
	else
		args = cell(1,nArg);
		for jj = 1:nArg
			childIndex = node.children(jj);
			assert(~isempty(recognised{childIndex}),...
				'SC:emlEngine:Recognize:ChildNotProcessed',...
				'A child recognition result was not available in postorder.');
			args{jj} = recognised{childIndex};
		end
		%
		if strcmp(node.op,'one')
			recognised{nodeIndex} = emlNode('one');
		elseif N
			% Four-button primitives correspond directly to standard exp,
			% subtraction, and natural logarithm operations.
			recognised{nodeIndex} = emlNode(node.op,args{:});
		else
			% The two-button EML primitive is exp(lhs)-log(rhs).
			recognised{nodeIndex} = emlNode('sub',...
				emlNode('exp',args{1}),emlNode('log',args{2}));
		end
	end
end
%
out = recognised{index.root};
%
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%emlRecognizeTree
function [n,d] = emlStandardTreeSize(tree)
% Count standard-expression nodes and calculate their maximum depth.
n = 1;
d = 1;
for kk = 1:numel(tree.args)
	if isstruct(tree.args{kk})
		[nArg,dArg] = emlStandardTreeSize(tree.args{kk});
		n = n+nArg;
		d = max(d,1+dArg);
	end
end
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%emlStandardTreeSize
function [ops,patterns,astCnt,needs,catalogue,lookup] = emlIdentityPatterns(N,registry)
% Generate and cache exact calculator implementations of standard operations.
% Each pattern is compiled from a symbolic standard expression whose
% placeholder nodes represent arbitrary complete calculator subtrees.
%
persistent cache2 cache4
%
if N
	if ~isempty(cache4)
		[ops,patterns,astCnt,needs,catalogue,lookup] = cache4{:};
		return
	end
else
	if ~isempty(cache2)
		[ops,patterns,astCnt,needs,catalogue,lookup] = cache2{:};
		return
	end
end
%
ops = {};
exc = {'one','num','exp','log'};
%
% Named functions and constants first.
for k = 1:numel(registry)
	a = registry(k).OUTAST;
	if registry(k).NARGS>=0 && numel(a) && ~any(strcmp(a,exc)) && ~any(strcmp(a,ops))
		ops{end+1} = a; %#ok<AGROW>
	end
end
%
% Ordinary operators, including unary prefix negation.
for k = 1:numel(registry)
	a = registry(k).OUTAST;
	if registry(k).NARGS<0 && numel(a) && ~any(strcmp(a,exc)) && ~any(strcmp(a,ops))
		ops{end+1} = a; %#ok<AGROW>
	end
end
%
% Primitive exp/log recognition last.
for c = {'exp','log'}
	if any(strcmp({registry.OUTAST},c)) && ~any(strcmp(c,ops))
		ops(end+1) = c; %#ok<AGROW>
	end
end
%
patterns = cell(size(ops));
astCnt = zeros(numel(patterns),1);
needs = zeros(numel(patterns),1);
for k = 1:numel(ops)
	x = emlFindStandardOutput(registry,ops{k});
	nArg = abs(registry(x).NARGS);
	needs(k) = nArg;
	arg = cell(1,nArg);
	for jj = 1:nArg
		arg{jj} = emlNode('placeholder',jj);
	end
	ast = emlNode(ops{k},arg{:});
	astCnt(k) = emlStandardTreeSize(ast);
	patterns{k} = emlCompileTree(N,ast,@()false,true,registry);
end
%
% Measure compiled-pattern specificity and distinct placeholder count.
nodeCnt = zeros(numel(patterns),1);
phsCnt = zeros(numel(patterns),1);
for kk = 1:numel(patterns)
	nodeCnt(kk) = emlPatternNodeCount(patterns{kk});
	phsCnt(kk) = emlPlaceholderCount(patterns{kk});
end
% Prefer the smallest standard AST first; specificity breaks ties.
[~,ord] = sortrows([astCnt,-nodeCnt,phsCnt,(1:numel(patterns))']);
ops = ops(ord);
patterns = patterns(ord);
astCnt = astCnt(ord);
needs = needs(ord);
%
% Keep a self-describing catalogue alongside the legacy parallel outputs.
% This lets the recogniser migrate in stages without changing its caller yet.
blank = struct('operation','','pattern',[],'argumentCount',0,...
	'standardNodeCount',0,'calculatorNodeCount',0,...
	'placeholderIndices',[],'rootOperation','','rootArity',0);
catalogue = repmat(blank,size(ops));
for kk = 1:numel(ops)
	indices = unique(emlPlaceholderIndices(patterns{kk}),'stable');
	catalogue(kk).operation = ops{kk};
	catalogue(kk).pattern = patterns{kk};
	catalogue(kk).argumentCount = needs(kk);
	catalogue(kk).standardNodeCount = astCnt(kk);
	catalogue(kk).calculatorNodeCount = emlPatternNodeCount(patterns{kk});
	catalogue(kk).placeholderIndices = indices;
	catalogue(kk).rootOperation = patterns{kk}.op;
	catalogue(kk).rootArity = numel(patterns{kk}.args);
end
%
% Group patterns by fixed root operation and arity. Recognition only needs
% to inspect the bucket matching the current indexed calculator node.
keys = cell(numel(catalogue),1);
for kk = 1:numel(catalogue)
	keys{kk} = sprintf('%s#%d',catalogue(kk).rootOperation,catalogue(kk).rootArity);
end
[uniqueKeys,~,group] = unique(keys,'stable');
lookup = repmat(struct('rootOperation','','rootArity',0,'entries',zeros(1,0)),numel(uniqueKeys),1);
for kk = 1:numel(uniqueKeys)
	ids = find(group==kk);
	lookup(kk).rootOperation = catalogue(ids(1)).rootOperation;
	lookup(kk).rootArity = catalogue(ids(1)).rootArity;
	lookup(kk).entries = ids(:)';
end
%
if N
	cache4 = {ops,patterns,astCnt,needs,catalogue,lookup};
else
	cache2 = {ops,patterns,astCnt,needs,catalogue,lookup};
end
%
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%emlIdentityPatterns
function n = emlPatternNodeCount(tree)
% Count operation nodes while excluding pattern placeholders.
if strcmp(tree.op,'placeholder')
	n = 0;
	return
end
n = 1;
for kk = 1:numel(tree.args)
	if isstruct(tree.args{kk})
		n = n+emlPatternNodeCount(tree.args{kk});
	end
end
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%emlPatternNodeCount
function n = emlPlaceholderCount(tree)
% Count distinct placeholders in a compiled identity pattern.
%
if strcmp(tree.op,'placeholder')
	n = 1;
	return
end
%
indices = [];
for kk = 1:numel(tree.args)
	if isstruct(tree.args{kk})
		indices = [indices,emlPlaceholderIndices(tree.args{kk})]; %#ok<AGROW>
	end
end
n = numel(unique(indices));
%
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%emlPlaceholderCount
function indices = emlPlaceholderIndices(tree)
% Return the placeholder indices contained in a pattern subtree.
%
if strcmp(tree.op,'placeholder')
	indices = tree.args{1};
	return
end
%
indices = [];
for kk = 1:numel(tree.args)
	if isstruct(tree.args{kk})
		indices = [indices,emlPlaceholderIndices(tree.args{kk})]; %#ok<AGROW>
	end
end
%
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%emlPlaceholderIndices
function bucket = emlFindPatternBucket(lookup,op,nArg)
% Return the precomputed catalogue bucket for an operation/arity pair.
bucket = [];
for kk = 1:numel(lookup)
	if lookup(kk).rootArity==nArg && strcmp(lookup(kk).rootOperation,op)
		bucket = kk;
		return
	end
end
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%emlFindPatternBucket
function [ok,captures] = emlMatchIndexedPattern(pattern,index,node,captures)
% Exact pattern match against indexed calculator nodes. Placeholder captures
% are node indices; repeated placeholders require structurally equal trees.
if strcmp(pattern.op,'placeholder')
	if numel(pattern.args)~=1
		ok = false;
		return
	end
	k = pattern.args{1};
	if ~isnumeric(k) || ~isscalar(k) || ~isfinite(k) || k<1 || k~=fix(k)
		ok = false;
		return
	end
	if numel(captures)<k
		captures{k} = [];
	end
	if isempty(captures{k})
		captures{k} = node;
		ok = true;
	else
		ok = emlIndexedTreeEqual(index,captures{k},node);
	end
	return
end
%
t = index.nodes(node);
ok = strcmp(pattern.op,t.op) && numel(pattern.args)==numel(t.children);
if ~ok
	return
end
for kk = 1:numel(pattern.args)
	if isstruct(pattern.args{kk})
		[ok,captures] = emlMatchIndexedPattern(...
			pattern.args{kk},index,t.children(kk),captures);
	else
		% Calculator leaves have no non-node arguments; this comparison also
		% supports any literal payloads in future calculator node types.
		ok = isequaln(pattern.args{kk},index.nodes(t.children(kk)));
	end
	if ~ok
		return
	end
end
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%emlMatchIndexedPattern
function tf = emlIndexedTreeEqual(index,a,b)
% Compare two indexed subtrees exactly without rebuilding either tree.
na = index.nodes(a);
nb = index.nodes(b);
tf = strcmp(na.op,nb.op) && numel(na.children)==numel(nb.children);
if ~tf
	return
end
for kk = 1:numel(na.children)
	if ~emlIndexedTreeEqual(index,na.children(kk),nb.children(kk))
		tf = false;
		return
	end
end
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%emlIndexedTreeEqual
function out = emlInfix(tree,parent,parentAssoc,side,registry)
%
if strcmp(tree.op,'num')
	% Numeric text is the only source of decimal points in formatted output.
	% Keep it as a single validated numeric token.
	out = tree.args{2};
	assert(ischar(out) && isrow(out) && ...
		~isempty(regexp(out,'^[+-]?(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?$','once')),...
		'SC:emlEngine:FormatStandard:InvalidNumber',...
		'Invalid numeric text in standard tree.');
	rgP = 9;
else
	idx = emlFindStandardOutput(registry,tree.op);
	assert(~isempty(idx),...
		'SC:emlEngine:FormatStandard:UnknownOperation',...
		'No standard output is registered for "%s".',tree.op)
	%
	rgS = registry(idx);
	rgO = rgS.OUTPUT;
	assert(ischar(rgO) && ~any(rgO=='.'),...
		'SC:emlEngine:FormatStandard:InvalidOutputToken',...
		'Output token for operation "%s" must not contain a decimal point.',tree.op);
	rgP = rgS.PRECEDENCE;
	rgA = rgS.ASSOCIATIVITY;
	%
	switch rgS.NARGS
		case 0
			out = rgO;
		case -1
			a = emlInfix(tree.args{1},rgP,rgA,+1,registry);
			if strcmp(tree.op,'neg')
				% Unary negation is a prefix operator, not a function call.
				out = [rgO,a];
			else
				% Named unary operations use conventional function notation.
				out = [rgO,'(',a,')'];
			end
		case -2
			left  = emlInfix(tree.args{1},rgP,rgA,-1,registry);
			right = emlInfix(tree.args{2},rgP,rgA,+1,registry);
			out = [left,rgO,right];
		otherwise
			n = numel(tree.args);
			c = cell(1,n);
			for k = 1:n
				c{k} = emlInfix(tree.args{k},0,0,0,registry);
			end
			out = [rgO,'(',strjoin(c,','),')'];
	end
end
%
% Parenthesize only when required by the parent operator's precedence.
wrap = rgP<parent;
if rgP==parent && parent
	if parentAssoc<0 && side>0, wrap=true; end
	if parentAssoc>0 && side<0, wrap=true; end
end
% A negative or unary-signed base must be grouped before exponentiation.
if parent==3 && side<0 && strcmp(tree.op,'neg'), wrap=true; end
if parent==4 && side>0 && strcmp(tree.op,'pow'), wrap=false; end
%
if wrap
	out = ['(',out,')'];
end
%
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%emlInfix
function val = emlEvalCalc(tree)
% Evaluate a calculator-primitive tree without recursive MATLAB calls.
%
% NODESTACK and STATESTACK hold the explicit depth-first traversal. VALSTACK
% holds completed child values in evaluation order.
nodeStack = {tree};
stateStack = 0;
valueStack = cell(1,0);
%
while ~isempty(nodeStack)
	node = nodeStack{end};
	state = stateStack(end);
	%
	switch node.op
		case 'one'
			assert(state==0 && isempty(node.args),...
				'SC:emlEngine:Tree:InvalidNode',...
				'Invalid one-node in calculator tree.');
			valueStack{end+1} = 1; %#ok<AGROW>
			nodeStack(end) = [];
			stateStack(end) = [];
		case {'exp','log'}
			if state==0
				assert(isscalar(node.args) && isstruct(node.args{1}),...
					'SC:emlEngine:Tree:InvalidArity',...
					'Invalid unary calculator node.');
				stateStack(end) = 1;
				nodeStack{end+1} = node.args{1}; %#ok<AGROW>
				stateStack(end+1) = 0; %#ok<AGROW>
			else
				assert(state==1,...
					'SC:emlEngine:Tree:InvalidState',...
					'Invalid unary calculator evaluation state.');
				arg = valueStack{end};
				valueStack(end) = [];
				if strcmp(node.op,'exp')
					valueStack{end+1} = exp(arg); %#ok<AGROW>
				else
					valueStack{end+1} = log(arg); %#ok<AGROW>
				end
				nodeStack(end) = [];
				stateStack(end) = [];
			end
		case {'eml','sub'}
			if state==0
				assert(numel(node.args)==2 && isstruct(node.args{1}) && isstruct(node.args{2}),...
					'SC:emlEngine:Tree:InvalidArity',...
					'Invalid binary calculator node.');
				stateStack(end) = 1;
				nodeStack{end+1} = node.args{1}; %#ok<AGROW>
				stateStack(end+1) = 0; %#ok<AGROW>
			elseif state==1
				stateStack(end) = 2;
				nodeStack{end+1} = node.args{2}; %#ok<AGROW>
				stateStack(end+1) = 0; %#ok<AGROW>
			else
				assert(state==2,...
					'SC:emlEngine:Tree:InvalidState',...
					'Invalid binary calculator evaluation state.');
				rhs = valueStack{end};
				lhs = valueStack{end-1};
				valueStack(end-1:end) = [];
				if strcmp(node.op,'eml')
					valueStack{end+1} = exp(lhs)-log(rhs); %#ok<AGROW>
				else
					valueStack{end+1} = lhs-rhs; %#ok<AGROW>
				end
				nodeStack(end) = [];
				stateStack(end) = [];
			end
		otherwise
			error('SC:emlEngine:Tree:UnexpectedNode',...
				'Unexpected calculator node "%s".',node.op)
	end
end
%
assert(isscalar(valueStack),...
	'SC:emlEngine:Tree:InvalidEvaluation',...
	'Calculator tree did not produce exactly one value.');
val = valueStack{1};
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%emlEvalCalc
function early = emlGetEarly(varargin)
%
assert(nargin<=1, ...
	'SC:emlEngine:GetEarly:TooManyInputs', ...
	'Too many inputs! One early-exit function handle is supported.');
%
if isempty(varargin)
	early = @()false;
else
	early = varargin{1};
	assert(isa(early,'function_handle'), ...
		'SC:emlEngine:GetEarly:NotFunctionHandle', ...
		'Early-exit must be a function handle.');
end
%
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%emlGetEarly
function emlCheckExit(fnh)
if fnh()
	error('SC:emlEngine:EarlyExit','Early Exit');
end
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%emlCheckExit
% Copyright (c) 2026 Stephen Cobeldick
%
% Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:
%
% The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.
%
% THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%license
