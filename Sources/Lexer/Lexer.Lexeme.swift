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
