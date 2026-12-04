#if Token
    public import Text
    public import Token

    extension Lexer {

        public struct Lexeme: Sendable, Equatable, Hashable {

            public let kind: Token.Kind

            public let range: Text.Range

            public let trivia: Trivia

            @inlinable
            public init(
                kind: Token.Kind,
                range: Text.Range,
                trivia: Trivia
            ) {
                self.kind = kind
                self.range = range
                self.trivia = trivia
            }
        }
    }

    extension Lexer.Lexeme {

        @available(*, deprecated, renamed: "trivia.leading")
        @inlinable
        public var leadingTriviaLength: Text.Count { trivia.leading }

        @available(*, deprecated, renamed: "trivia.trailing")
        @inlinable
        public var trailingTriviaLength: Text.Count { trivia.trailing }

        @available(
            *,
            deprecated,
            message: "rewrite: Lexeme.init(kind: $0, range: $1, trivia: .init(leading: $2, trailing: $3))"
        )
        @inlinable
        public init(
            kind: Token.Kind,
            range: Text.Range,
            leadingTriviaLength: Text.Count,
            trailingTriviaLength: Text.Count
        ) {
            self.init(
                kind: kind,
                range: range,
                trivia: Trivia(leading: leadingTriviaLength, trailing: trailingTriviaLength)
            )
        }
    }

    extension Lexer.Lexeme {

        @inlinable
        public var token: Token {
            Token(kind: kind, range: range)
        }

        @inlinable
        public var isAtEnd: Bool {
            kind == .endOfFile
        }
    }
#endif
