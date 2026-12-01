function emlCalculator
% A two-button or four-button scientific calculator. For entertainment purposes.
%
% The original article "All elementary functions from a single operator" by
% Andrzej Odrzywołek is available here: <https://arxiv.org/html/2603.21852v2>
%
%%% Syntax %%%
%
%   emlCalculator()
%
% Opens the calculator GUI, or raises the existing GUI if it is already open.
%
% Calculator  | Buttons       | Notes
% ------------|---------------|--------------------------------------------
% Two  button | 1  EML        | EML(a,b) = exp(a)-ln(b)
% Four button | 1  -  exp  ln |
%
% The left panel represents the complete two- or four-button calculator.
% Two/four buttons at the bottom enter the calculation in reverse Polish
% notation (RPN), thus avoiding any extra buttons. The figure shows:
% 1. the calculation result, styled as a green calculator screen;
% 2. the expression using parenthesis notation;
% 3. the expression using RPN notation;
% 4. the expression using standard operations.
% The expressions are all editable and update the calculation.
%
% The right panel shows the expression using standard operations: see the
% EMLENGINE help for the complete list of supported operations.
%
% The result uses base MATLAB double arithmetic. And yes: the result
% really is generated using only exp(), subtraction, and log()!
% As a result some corner-case values can return Inf or NaN or similar
% values: this is simply due to the mathematical identities used.
%
%% Dependencies %%
%
% * MATLAB R2020a or later.
% * emlEngine.m class.
%
% See Also EML EMLENGINE
persistent fgh
% Release | Feature
% --------|--------
% R2020b  | uitextarea: WordWrap, ValueChangingFcn.
% R2020a  | uifigure: Pointer property ('watch')
% R2019b  | uigridlayout weighted row and column sizes; uitextarea
% R2016b  | uidropdown, uieditfield, and string conversion
% R2016a  | uifigure, uipanel, uibutton, uieditfield, uitextarea, uidropdown, uilabel in uifigure
% R2014b  | dot-notation get/set on graphics object handles, ishghandle
% R2013a  | gobjects
%
if isempty(fgh) || ~ishghandle(fgh)
	fgh = emlNewFig();
else
	figure(fgh);
end
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
function uiFigH = emlNewFig()
% Creates a new UIFIGURE and own all mutable state in this one workspace.
% Every callback is a nested function here so that repeated calls to the
% parent/main function never create a second, competing closure.
%
cStack = {};
reqGen = 0;
isUpDt = false;
%
%% Figure and Main Layout %%
%
uiFigH = uifigure;
uiFigH.Name = 'EML Calculator';
uiFigH.Tag = mfilename;
uiFigH.HandleVisibility = 'off';
uiFigH.IntegerHandle = 'off';
uiFigH.Pointer = 'watch';
%
drawnow()
%
uiGri0 = uigridlayout(uiFigH,[1,2]);
uiGri0.ColumnWidth = {'1x','1x'};
%
%% Calculator Panel %%
%
uiPanL = uipanel(uiGri0);
uiPanL.Title = 'Calculator';
uiPanL.Layout.Row = 1;
uiPanL.Layout.Column = 1;
%
uiGriL = uigridlayout(uiPanL,[4,4]);
uiGriL.RowHeight = {'2x','3x','3x','1x'};
uiGriL.ColumnWidth  = {'1x','1x','1x','1x'};
%
% Result & Formula Fields %%
%
numFld = uitextarea(uiGriL);
numFld.WordWrap = 'on';
numFld.Editable = 'off';
numFld.Value = 'Initialising...';
numFld.HorizontalAlignment = 'right';
numFld.FontName = 'Monospaced';
numFld.FontSize = 18;
numFld.FontWeight = 'bold';
numFld.BackgroundColor = [0.08,0.12,0.09];
numFld.FontColor = [0.35,1,0.45];
numFld.Layout.Row = 1;
numFld.Layout.Column = [1,4];
numFld.Tooltip = 'Numeric result';
%
parTxA = uitextarea(uiGriL);
parTxA.Visible = 'on';
parTxA.Enable = 'off';
parTxA.Value = {''};
parTxA.WordWrap = 'on';
parTxA.FontName = 'Monospaced';
parTxA.FontSize = 13;
parTxA.ValueChangingFcn = @parenEdited;
parTxA.ValueChangedFcn = @parenEdited;
parTxA.Layout.Row = 2;
parTxA.Layout.Column = [1,4];
parTxA.Tooltip = 'Editable parenthesized notation';
%
rpnTxA = uitextarea(uiGriL);
rpnTxA.Visible = 'on';
rpnTxA.Enable = 'off';
rpnTxA.Value = {''};
rpnTxA.WordWrap = 'on';
rpnTxA.FontName = 'Monospaced';
rpnTxA.FontSize = 13;
rpnTxA.ValueChangingFcn = @rpnEdited;
rpnTxA.ValueChangedFcn = @rpnCommitted;
rpnTxA.Layout.Row = 3;
rpnTxA.Layout.Column = [1,4];
rpnTxA.Tooltip = 'Editable reverse Polish notation';
%
%% Calculator Buttons %%
%
c2but1 = uibutton(uiGriL);
c2but1.Visible = 'off';
c2but1.Enable = 'off';
c2but1.Text = '1';
c2but1.FontSize = 16;
c2but1.ButtonPushedFcn = @pushOne;
c2but1.Tooltip = 'Push the number 1 onto the calculator stack.';
c2but1.Layout.Row = 4;
c2but1.Layout.Column = [1,2];
%
c2but2 = uibutton(uiGriL);
c2but2.Visible = 'off';
c2but2.Enable = 'off';
c2but2.Text = 'EML';
c2but2.FontSize = 16;
c2but2.ButtonPushedFcn = {@applyBinary,'eml'};
c2but2.Tooltip = 'Apply the EML binary operation to the top two stack values.';
c2but2.Layout.Row = 4;
c2but2.Layout.Column = [3,4];
c2but2.Visible = 'off';
%
c2buts = [c2but1;c2but2];
%
c4but1 = uibutton(uiGriL);
c4but1.Visible = 'off';
c4but1.Enable = 'off';
c4but1.Text = '1';
c4but1.FontSize = 16;
c4but1.ButtonPushedFcn = @pushOne;
c4but1.Tooltip = 'Push the number 1 onto the calculator stack.';
c4but1.Layout.Row = 4;
c4but1.Layout.Column = 1;
c4but1.Visible = 'off';
%
c4but2 = uibutton(uiGriL);
c4but2.Visible = 'off';
c4but2.Enable = 'off';
c4but2.Text = '-';
c4but2.FontSize = 16;
c4but2.ButtonPushedFcn = {@applyBinary,'sub'};
c4but2.Tooltip = 'Subtract the top stack value from the preceding stack value.';
c4but2.Layout.Row = 4;
c4but2.Layout.Column = 2;
c4but2.Visible = 'off';
%
c4but3 = uibutton(uiGriL);
c4but3.Visible = 'off';
c4but3.Enable = 'off';
c4but3.Text = 'exp';
c4but3.FontSize = 16;
c4but3.ButtonPushedFcn = {@applyUnary,'exp'};
c4but3.Tooltip = 'Apply the exponential operation to the top stack value.';
c4but3.Layout.Row = 4;
c4but3.Layout.Column = 3;
c4but3.Visible = 'off';
%
c4but4 = uibutton(uiGriL);
c4but4.Visible = 'off';
c4but4.Enable = 'off';
c4but4.Text = 'ln';
c4but4.FontSize = 16;
c4but4.ButtonPushedFcn = {@applyUnary,'log'};
c4but4.Tooltip = 'Apply the natural logarithm operation to the top stack value.';
c4but4.Layout.Row = 4;
c4but4.Layout.Column = 4;
c4but4.Visible = 'off';
%
c4buts = [c4but1;c4but2;c4but3;c4but4];
%
%% Supplementary Controls Panel %%
%
uiPanR = uipanel(uiGri0);
uiPanR.Title = 'Supplementary Controls';
uiPanR.Layout.Row = 1;
uiPanR.Layout.Column = 2;
%
uiGriR = uigridlayout(uiPanR,[8,4]);
uiGriR.RowHeight = {'2x','1x','1x','1x','1x','1x','1x','1x'};
uiGriR.ColumnWidth = {'1x','1x','1x','1x'};
%
% Standard notation.
stdTxA = uitextarea(uiGriR);
stdTxA.Visible = 'on';
stdTxA.Enable = 'off';
stdTxA.Value  = {''};
stdTxA.WordWrap = 'on';
stdTxA.FontName = 'Monospaced';
stdTxA.FontSize = 13;
stdTxA.ValueChangingFcn = @standardEdited;
stdTxA.ValueChangedFcn = @standardEdited;
stdTxA.Layout.Row = 1;
stdTxA.Layout.Column = [1,4];
stdTxA.Tooltip = 'Editable standard mathematical notation.';
%
% Preserve the default text colours for restoring valid input after errors.
txtCol = parTxA.FontColor;
errCol = [0.85,0,0];
%
% Reset and calculator selection share the second grid row.
resetB = uibutton(uiGriR);
resetB.Visible = 'on';
resetB.Enable = 'off';
resetB.Text = 'Reset';
resetB.ButtonPushedFcn = @resetAll;
resetB.Layout.Row = 2;
resetB.Layout.Column = [1,2];
resetB.Tooltip = 'Clear the current result and expression fields.';
%
calcDD = uidropdown(uiGriR);
calcDD.Visible = 'on';
calcDD.Enable = 'off';
calcDD.Items = {'two buttons','four buttons'};
calcDD.ItemsData = [false,true];
calcDD.ValueChangedFcn = @emlButtonsChanged;
calcDD.Layout.Row = 2;
calcDD.Layout.Column = [3,4];
calcDD.Tooltip = 'Choose from two-button or four-button calculators.';
%
% Demonstration expressions:
demoEx = {...
	'1+1',       '3-2',       '2*3',       '6/3';...
	'2^3',       '-2',        'sqrt(2)',   'exp(1)';...
	'ln(e)',     'sigmoid(0)','sin(pi/2)', 'cos(0)';...
	'tan(pi/4)', 'acos(0.5)', 'atan(1)',   'sinh(0)';...
	'cosh(0)',   'tanh(0)',   'log(2,8)',  'hypot(3,4)'};
demoBO = gobjects(5,4);
for r = 1:5
	for c = 1:4
		demoTx = demoEx{r,c};
		demo1B = uibutton(uiGriR);
		demo1B.Visible = 'on';
		demo1B.Enable = 'off';
		demo1B.Text = demoTx;
		demo1B.ButtonPushedFcn = {@loadDemoText,demoTx,'Demo loaded.'};
		demo1B.Layout.Row = 2+r;
		demo1B.Layout.Column = c;
		demo1B.Tooltip = sprintf('Load and calculate the example %s.',demoTx);
		demoBO(r,c) = demo1B;
	end
end
%
% Keep feedback separate from the standard-notation editor.
fBackL = uilabel(uiGriR);
fBackL.Text = 'Initialising...';
fBackL.WordWrap = 'on';
fBackL.Layout.Row = 8;
fBackL.Layout.Column = [1,4];
fBackL.Tooltip = 'Displays calculator status, errors, warnings, and test progress.';
%
drawnow()
%
%% Initialize Recognition Patterns Before Enabling the GUI %%
%
% Build both witness sets now, so the first user calculation
% does not incur the one-time identity-pattern compilation delay.
%
try
	emlEng = emlEngine();
catch ME
	numFld.Value = 'Failed: please restart!';
	fBackL.Text = 'Engine failed.';
	uiFigH.Pointer = 'arrow';
	drawnow
	rethrow(ME)
end
%
emlObjVisibile();
emlObjEnable();
%
fBackL.Text = 'Ready.';
numFld.Value = '';
uiFigH.Pointer = 'arrow';
%
drawnow()
%
%% Calculator Callbacks %%
%
	function pushOne(src,~)
		emlBeginUpdate(src);
		% Appends the terminal one to the calculator stack.
		cStack{end+1} = emlEng.emlMakeTree(calcDD.Value,'one');
		emlCommitStack('button','Pushed 1.');
	end
%
	function applyBinary(src,~,op)
		emlBeginUpdate(src);
		% Applies the selected binary calculator operation.
		if numel(cStack)<2
			emlFeedback('%s requires two stack operands.',upper(op))
			return
		end
		b = cStack{end};
		a = cStack{end-1};
		cStack(end-1:end) = [];
		cStack{end+1} = emlEng.emlMakeTree(calcDD.Value,op,a,b);
		emlCommitStack('button',sprintf('Applied %s.',emlDispOp(op)))
	end
%
	function applyUnary(src,~,op)
		emlBeginUpdate(src);
		% Applies the selected unary calculator operation.
		if isempty(cStack)
			emlFeedback('%s requires one stack operand.',emlDispOp(op))
			return
		end
		a = cStack{end};
		cStack{end} = emlEng.emlMakeTree(calcDD.Value,op,a);
		emlCommitStack('button',sprintf('Applied %s.',emlDispOp(op)))
	end
%
%% Editable Expression Callbacks %%
%
	function parenEdited(src,evt)
		% Parses and commits edited parenthesized notation.
		if isUpDt
			return
		end
		emlBeginUpdate(src);
		txt = emlJoinLines(emlEventValue(src,evt));
		if isempty(txt)
			src.FontColor = txtCol;
			emlCommitCleared('parentheses');
			return
		end
		early = emlExitFactory(reqGen);
		try
			st = emlEng.emlParseParen(calcDD.Value,txt,early);
		catch ME
			if isEarlyExit(ME)
				return
			end
			src.FontColor = errCol;
			emlFeedback('Parenthesized notation error: %s',ME.message)
			return
		end
		if early()
			return
		end
		src.FontColor = txtCol;
		cStack = {st};
		emlCommitStack('parentheses','Parenthesized notation accepted.');
	end
%
	function rpnEdited(src,evt)
		% ValueChangingData.Value is the proposed live-edit value.
		processRPNText(src,emlEventValue(src,evt))
	end
%
	function rpnCommitted(src,~)
		% Read the control itself on commit, avoiding any stale event payload.
		processRPNText(src,src.Value)
	end
%
	function processRPNText(src,value)
		% Parses and commits calculator stack text.
		if isUpDt
			return
		end
		emlBeginUpdate(src);
		txt = emlJoinLines(value);
		if isempty(txt)
			src.FontColor = txtCol;
			emlCommitCleared('rpn')
			return
		end
		early = emlExitFactory(reqGen);
		try
			st = emlEng.emlParseRPN(calcDD.Value,txt,early);
		catch ME
			if isEarlyExit(ME)
				return
			end
			src.FontColor = errCol;
			emlSetArea(stdTxA,'Error')
			emlFeedback('RPN notation error: %s',ME.message)
			return
		end
		if early()
			return
		end
		src.FontColor = txtCol;
		cStack = st;
		emlCommitStack('rpn','RPN notation accepted.')
	end
%
	function standardEdited(src,evt)
		% Parses and compiles edited standard notation.
		if isUpDt
			return
		end
		emlBeginUpdate(src);
		txt = emlJoinLines(emlEventValue(src,evt));
		if isempty(txt)
			src.FontColor = txtCol;
			emlCommitCleared('standard')
			return
		end
		early = emlExitFactory(reqGen);
		try
			cvt = emlEng.emlParseStandard(txt,early);
		catch ME
			if isEarlyExit(ME)
				return
			end
			src.FontColor = errCol;
			emlFeedback('Standard notation error: %s',ME.message); return
		end
		if early()
			return
		end
		src.FontColor=txtCol;
		try
			ctt = emlEng.emlCompile(calcDD.Value,cvt,early);
		catch ME
			if isEarlyExit(ME)
				return
			end
			emlFeedback('Valid standard notation is unavailable in %s mode: %s',calcDD.Value,ME.message);
			return
		end
		if early()
			return
		end
		cStack = {ctt};
		emlCommitStack('standard','Standard notation compiled into the calculator.')
	end
%
%% Calculator Reset, and Demo Callbacks %%
%
	function emlButtonsChanged(src,evt)
		% Converts the current expression when the buttons change.
		new = src.Value;
		if isprop(evt,'PreviousValue')
			old = evt.PreviousValue;
		else
			old = ~new;
		end
		if old==new
			return
		end
		emlBeginUpdate(src);
		% The dropdown is the single source of truth for the calculator.
		emlObjVisibile()
		if numel(cStack)~=1
			cStack = {};
			emlCommitStack('buttons','Calculator buttons changed.')
			return
		end
		% Recognise the old-mode expression, then compile that standard
		% expression in the newly selected mode. Clear it if unsupported.
		try
			cv = emlEng.emlRecognize(old,cStack{1},emlExitFactory(reqGen));
			ct = emlEng.emlCompile(new,cv,emlExitFactory(reqGen));
		catch ME
			if isEarlyExit(ME)
				return
			end
			cStack = {};
			emlCommitStack('buttons','Calculator buttons changed; the previous expression could not be converted.')
			return
		end
		cStack = {ct};
		emlCommitStack('buttons','Calculator buttons changed.')
	end
%
	function resetAll(src,~)
		emlBeginUpdate(src);
		% Clears the calculator state and notation fields.
		cStack = {};
		emlSetArea(parTxA,'');
		emlSetArea(rpnTxA,'');
		emlSetArea(stdTxA,'');
		numFld.Value = '';
		emlFeedback('Calculator reset.');
	end
%
	function loadDemoText(src,~,txt,msg)
		emlBeginUpdate(src);
		% Compiles and loads a demonstration expression.
		try
			cv = emlEng.emlParseStandard(txt,emlExitFactory(reqGen));
			ct = emlEng.emlCompile(calcDD.Value,cv,emlExitFactory(reqGen));
		catch ME
			if isEarlyExit(ME)
				return
			end
			emlFeedback('Demo error: %s',ME.message);
			return
		end
		cStack = {ct};
		% A demo is a programmatic stack update, not an edit originating
		% in the standard-notation textarea. Let commitStack refresh all
		% notation views, including the standard-notation textarea.
		emlCommitStack('demo',msg);
	end
%%
%% State and Display Helpers %%
%
	function fnh = emlExitFactory(chkGen)
		% Periodically yield to the UI and abandon work superseded by new input.
		tch = tic;
		fnh = @exitNow;
		function tf = exitNow()
			% Checks whether the current calculation was superseded.
			if toc(tch)>0.15
				drawnow
				tch = tic;
			end
			tf = chkGen~=reqGen || ~ishghandle(uiFigH);
		end
	end
%
	function emlCommitCleared(source)
		% Clears derived calculator state and displays.
		cStack = {};
		if ~strcmpi(source,'parentheses')
			emlSetArea(parTxA,'');
		end
		if ~strcmpi(source,'rpn')
			emlSetArea(rpnTxA,'');
		end
		if ~strcmpi(source,'standard')
			emlSetArea(stdTxA,'');
		end
		numFld.Value = '';
		emlFeedback('Expression cleared.');
	end
%
	function emlCommitStack(src,msg)
		% Refresh derived views while preserving the editor that initiated input.
		if ~strcmpi(src,'rpn')
			emlSetArea(rpnTxA,emlEng.emlFormatStack(calcDD.Value,cStack,'rpn'));
		end
		if ~strcmpi(src,'parentheses')
			emlSetArea(parTxA,emlEng.emlFormatStack(calcDD.Value,cStack,'paren'));
		end
		drawnow()
		if isscalar(cStack)
			early = emlExitFactory(reqGen);
			try
				val = emlEng.emlEvaluate(cStack{1});
			catch ME
				numFld.Value = '(not evaluable)';
				emlFeedback('%s Numeric evaluation failed: %s',msg,ME.message);
				return
			end
			numFld.Value = emlFormatNumber(val);
			drawnow()
			try
				if ~strcmpi(src,'standard')
					cv = emlEng.emlRecognize(calcDD.Value,cStack{1},early);
					emlSetArea(stdTxA,emlEng.emlFormatStandard(cv))
				end
			catch ME
				% Superseded by newer input: the newer callback updates the display.
				if isEarlyExit(ME)
					return
				end
				rethrow(ME)
			end
		else
			if ~strcmpi(src,'standard')
				emlSetArea(stdTxA,sprintf('[stack contains %d expressions]',numel(cStack)))
			end
			numFld.Value = '';
		end
		emlFeedback('%s Stack depth: %d.',msg,numel(cStack))
		drawnow()
	end
%
%% Startup Helpers %%
%
	function emlObjEnable()
		% Enables calculator controls after initialization.
		set([parTxA;rpnTxA;c2buts;c4buts;stdTxA;resetB;calcDD;demoBO(:)],'Enable','on');
	end
%
	function emlObjVisibile()
		% Selects the visible calculator buttons.
		if calcDD.Value % four
			set(c2buts,'Visible','off');
			set(c4buts,'Visible','on');
		else % two
			set(c2buts,'Visible','on');
			set(c4buts,'Visible','off');
		end
	end
%
%% Text, Feedback, and Test Helpers %%
%
	function emlSetArea(hnd,txt)
		% Suppress edit callbacks while programmatically refreshing a text area.
		isUpDt = true;
		try
			hnd.Value = emlSplitLines(txt);
			hnd.FontColor = txtCol;
		catch ME
			isUpDt = false;
			rethrow(ME)
		end
		isUpDt = false;
	end
%
	function emlBeginUpdate(src)
		% Invalidate older work, then show the busy cursor before processing.
		reqGen = reqGen+1;
		uiFigH.Pointer = 'watch';
		fBackL.Text = 'Processing...';
		numFld.Value = '...';
		if ~isequal(src,stdTxA)
			stdTxA.Value = {'Processing...'};
		end
		drawnow()
	end
%
	function emlFeedback(varargin)
		% Displays final status, then restores the normal cursor.
		fBackL.Text = sprintf(varargin{:});
		uiFigH.Pointer = 'arrow';
		drawnow()
	end
%
end
%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
function t = emlJoinLines(c)
% Joins editor lines into expression text.
if iscell(c)
	c = sprintf('\n%s',c{:});
end
t = strtrim(c);
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%emlJoinLines
function c = emlSplitLines(t)
% Splits expression text for an editor.
c = regexp(t,'\s*\n\s*','split');
c(1,end+1:1) = {''};
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%emlSplitLines
function val = emlEventValue(src,evt)
% Returns the current or proposed editor value.
if ~isempty(evt) && isprop(evt,'Value')
	val = evt.Value;
else
	val = src.Value;
end
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%emlEventValue
function op = emlDispOp(op)
% Map internal operation names to their calculator-key display labels.
switch op
	case 'log'
		op = 'ln';
	case 'sub'
		op = '-';
end
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%emlDispOp
function s = emlFormatNumber(v)
% Format a numeric scalar for display in the calculator result field.
if ~isnumeric(v) || ~isscalar(v)
	s = '(not scalar numeric)';
elseif isreal(v)
	s = sprintf('%.15g',v);
else
	s = sprintf('%.12g\0%+.12gi',real(v),imag(v));
	s = regexprep(s,'\0([+-])',' $1 ');
end
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%emlFormatNumber
function tf = isEarlyExit(ME)
tf = ~isempty(regexp(ME.identifier,'^SC:\w+:EarlyExit$','once'));
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%isEarlyExit
% Copyright (c) 2026 Stephen Cobeldick
%
% Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:
%
% The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.
%
% THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%license