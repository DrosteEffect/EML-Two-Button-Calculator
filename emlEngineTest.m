function emlEngineTest()
% Display numerical results for standard-expression compilation
% and evaluation in both calculator modes.
%
eng = emlEngine();
%
% {Expression,approximate numeric value;...}
T = {
	'1+2*3'       , 7
	'-2.5'        , -2.5
	'e'           , exp(1)
	'pi'          , pi
	'phi'         , (1+sqrt(5))/2
	'tau'         , 2*pi
	'i^2'         , -1
	'exp(1)'      , exp(1)
	'log(e)'      , 1
	'sqrt(2)'     , sqrt(2)
	'2^3'         , 8
	'2/3'         , 2/3
	'sin(pi/6)'   , sin(pi/6)
	'cos(pi/3)'   , cos(pi/3)
	'tan(pi/4)'   , tan(pi/4)
	'asin(0.5)'   , asin(0.5)
	'acos(0.5)'   , acos(0.5)
	'atan(1)'     , atan(1)
	'sinh(0.5)'   , sinh(0.5)
	'cosh(0.5)'   , cosh(0.5)
	'tanh(0.5)'   , tanh(0.5)
	'asinh(0.5)'  , asinh(0.5)
	'acosh(2)'    , acosh(2)
	'atanh(0.5)'  , atanh(0.5)
	'sigmoid(0)'  , 0.5
	'hypot(3,4)'  , 5
	'log(2,8)'    , 3
	'sqrt(-1)'    , 1i
	'asin(1)'     , pi/2
	'acos(1)'     , 0
	'acosh(1)'    , 0
	};
%
for N = [false,true]
	%
	fprintf('\n%d-button mode:\n',2+2*N)
	fprintf('%-16s %-28s %-28s\n','Expression','Expected','Calculated')
	%
	for k = 1:size(T,1)
		xpr = T{k,1};
		xpa = T{k,2};
		%
		try
			std = eng.emlParseStandard(xpr);
			clc = eng.emlCompile(N,std);
			act = eng.emlEvaluate(clc);
			%
			fprintf('%-16s %-28s %-28s\n',xpr,mat2str(xpa,15),mat2str(act,15))
			%
		catch exc
			fprintf('%-16s ERROR: %s\n',xpr,exc.message)
		end
	end
end
%
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%