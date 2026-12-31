# lexer

Use this package to turn a borrowed byte span into tokens without copying it.

Class: atom.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/lexer", branch: "main")`
- `.product(name: "Lexer", package: "lexer")`

Module `Either` here has the same name as the one of pointfreeco/swift-prelude; to use both, write:

`.product(name: "Either", package: "swift-prelude", moduleAliases: ["Either": "PointFreeEither"])`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

## Products

- `Lexer` (library)

## Traits

- `Token`

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Lexer

- `Lexer` (enum)
- `Lexer.Classify` (enum)
- `Lexer.Error` (enum)
- `Lexer.Lexeme` (struct)
- `Lexer.Lexeme.Trivia` (struct)
- `Lexer.Position` (struct)
- `Lexer.Pull` (enum)
- `Lexer.Pull.Assemble` (enum)
- `Lexer.Pull.Assemble.Strategy` (protocol)
- `Lexer.Pull.Stream` (struct)
- `Lexer.Pull.Tokens` (protocol)
- `Lexer.Scanner` (struct)
- `Lexer.Trivia` (enum)
