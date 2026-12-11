#if Token
    public import Text

    extension Lexer.Lexeme {

        public struct Trivia: Sendable, Equatable, Hashable {

            public let leading: Text.Count

            public let trailing: Text.Count

            @inlinable
            public init(leading: Text.Count, trailing: Text.Count) {
                self.leading = leading
                self.trailing = trailing
            }
        }
    }
#endif
