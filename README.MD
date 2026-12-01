# EML Calculator

An experimental MATLAB calculator inspired by the idea that a surprisingly small set of mathematical operations can be used to construct a much larger collection of functions.

The project implements both a **two-button calculator** and a **four-button calculator**. It is based on the ideas presented in Andrzej Odrzywołek's article, *All elementary functions from a single operator*.

**Important:** This project is purely for entertainment and for exploring the original author's ideas. It is not a serious calculator, a general-purpose numerical library, or a replacement for MATLAB's built-in mathematical functions. Results are not guaranteed to be sensible or numerically reliable for every input.

## Background and inspiration

- [Original article: All elementary functions from a single operator](https://arxiv.org/html/2603.21852v2)
- [Numberphile: A Two-Button Calculator That Does Everything](https://www.youtube.com/watch?v=LxVW3b8jVdE)

The central idea is to construct mathematical operations and functions from a very small set of primitives.

The two calculator configurations are:

| Calculator | Available buttons | Primitive operation |
|---|---|---|
| Two-button | `1`, `EML` | `EML(a,b) = exp(a) - log(b)` |
| Four-button | `1`, `-`, `exp`, `ln` | One, subtraction, exponential and natural logarithm |

Using these primitives, the engine builds expressions for familiar operations such as addition, multiplication, division, powers, trigonometric functions and hyperbolic functions.

The project is inspired by the mathematical constructions in the original article, rather than being a line-by-line reproduction of its implementation. Some identities used by this engine differ from those used by the author. Where appropriate, alternatives have been chosen with reasonable behaviour for MATLAB double-precision floating-point arithmetic in mind.

## What the project does

The calculator provides a graphical interface for experimenting with expressions in either calculator configuration.

It displays several representations of the current calculation:

1. **Numerical result** — the evaluated result using MATLAB double-precision arithmetic.
2. **Parenthesised notation** — the expression written using the selected calculator's primitive operations.
3. **Reverse Polish notation (RPN)** — the same calculation represented as a stack-based expression.
4. **Standard mathematical notation** — the corresponding familiar mathematical expression, where the engine can recognise one.

The expression fields are editable. This makes it possible to enter an expression in standard notation, compile it into the selected calculator, and inspect the resulting primitive expression. Conversely, an expression constructed from calculator operations can be analysed and displayed in standard notation when a matching identity is recognised.

The interface also includes example expressions to make experimentation easier.

## Numerical limitations and expectations

This project is deliberately impractical. Its purpose is to demonstrate and explore an interesting mathematical idea, not to provide dependable numerical computation.

The engine evaluates expressions using MATLAB's standard double-precision floating-point arithmetic. Although the mathematical identities are valid under their appropriate assumptions, their numerical implementations can behave poorly in floating-point arithmetic.

For example:

- Some expressions can evaluate to `Inf` or `NaN`.
- Some real-valued inputs can produce complex results.
- Expressions near singularities or mathematical branch points can be particularly problematic.
- Algebraically equivalent expressions can produce different numerical results because of rounding, cancellation, overflow or underflow.
- An identity that is mathematically valid in a particular domain does not necessarily behave sensibly outside that domain.

These behaviours are not necessarily implementation errors: they can be direct consequences of the identities used to construct the operations.

**Do not rely on this calculator for serious calculations, engineering work, scientific results or any application where numerical accuracy matters.** If you need a reliable result, use MATLAB's built-in functions instead.

## Requirements

- MATLAB R2020a or later.
- Both project files in the MATLAB path:
  - `emlCalculator.m`
  - `emlEngine.m`

## Getting started

Place both MATLAB files in the same folder, add that folder to the MATLAB path, and run:

```matlab
emlCalculator
```

This opens the graphical calculator. If it is already open, running the command again raises the existing window.

Use the drop-down selector to switch between the two-button and four-button configurations.

The calculator starts with example expressions available in the supplementary controls. You can also enter your own expressions in the standard mathematical notation field.

## Project files

### `emlCalculator.m`

The graphical user interface and interactive calculator.

Responsibilities include:

- Creating and managing the calculator window.
- Providing the two-button and four-button interfaces.
- Maintaining the calculator's expression stack.
- Handling button presses and editable expression fields.
- Parsing and compiling user-entered expressions.
- Updating the numerical result and the different expression representations.
- Providing example expressions for experimentation.

This file handles the interactive experience. The mathematical expression handling and calculator implementation are delegated to `emlEngine`.

### `emlEngine.m`

The underlying calculation engine.

This is a MATLAB class that provides the functionality required to parse, compile, recognise, format and evaluate expressions.

Its main public methods are:

| Method | Purpose |
|---|---|
| `emlMakeTree` | Create and validate a calculator expression tree. |
| `emlParseStandard` | Parse standard mathematical notation. |
| `emlParseRPN` | Parse calculator reverse Polish notation. |
| `emlParseParen` | Parse parenthesised calculator notation. |
| `emlCompile` | Convert a standard expression tree into the selected calculator's primitives. |
| `emlRecognize` | Attempt to identify a standard mathematical expression represented by a calculator tree. |
| `emlFormatStack` | Format calculator expressions in RPN or parenthesised notation. |
| `emlFormatStandard` | Format a recognised standard expression. |
| `emlEvaluate` | Evaluate a calculator expression tree. |

The engine maintains separate representations for standard mathematical expressions and calculator expressions. This allows familiar mathematical operations to be translated into calculator primitives and, where possible, recognised again afterwards.

The standard-expression parser supports constants and operations including:

- Constants: `1`, `i`, `e`, `phi`, `pi` and `tau`.
- Arithmetic: addition, subtraction, multiplication, division and exponentiation.
- Exponential and logarithmic functions.
- Square root and logistic sigmoid.
- Trigonometric and inverse trigonometric functions.
- Hyperbolic and inverse hyperbolic functions.
- Logarithms with an arbitrary base.
- `hypot`.

See the class documentation in `emlEngine.m` for the supported spellings and details.

## Development status

This project is still in development. Its implementation, expression recognition and numerical behaviour may change.

Contributions, suggestions, bug reports and experiments are welcome. In particular, useful contributions might explore:

- Additional mathematical identities and alternative constructions.
- Numerical behaviour and interesting edge cases.
- Improvements to expression recognition and formatting.
- Parser and calculator usability.
- Examples that demonstrate the capabilities or limitations of the approach.

Please keep the project's experimental and entertainment-focused nature in mind when proposing changes. A mathematically elegant identity is not automatically a numerically suitable implementation, and a numerically convenient implementation may differ from the exact construction used in the original article.

## Contributing

Feel free to open an issue or submit a pull request.

When reporting an unexpected result, please include the expression, calculator mode (two-button or four-button), MATLAB version and the result observed. Examples that demonstrate the issue are especially helpful.

There is no expectation that every mathematical edge case will be handled like a conventional calculator. The aim is to explore the idea, learn from its implementation and have some fun along the way.

## Acknowledgements

This project is inspired by the work of **Andrzej Odrzywołek**, particularly the article *All elementary functions from a single operator*, and by the Numberphile video introducing the two-button calculator idea.

All credit for the original mathematical idea belongs to its original author. This MATLAB project is an independent experimental implementation.