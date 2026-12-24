#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Byte
    import Lexer
    import Testing
    import Text
    import Token

    extension Allocations {
        // WHY: set once and never mutated.
        nonisolated(unsafe) static let source: [Byte] = "let x = 1".utf8.map(Byte.init(bitPattern:))

        // WHY: set once and never mutated.
        nonisolated(unsafe) static let keyword: [UInt8] = Array("return".utf8)

        // WHY: set once and never mutated.
        nonisolated(unsafe) static let range: Text.Range = {
            do throws(Text.Range.Error) {
                return try Text.Range(start: Text.Position(Ordinal(0)), end: Text.Position(Ordinal(3)))
            } catch {
                preconditionFailure("0..<3 is a valid range")
            }
        }()

        // WHY: set once and never mutated.
        nonisolated(unsafe) static let trivia = Lexer.Lexeme.Trivia(leading: .zero, trailing: Text.Count(Cardinal.one))

        // WHY: set once and never mutated.
        nonisolated(unsafe) static let lexeme = Lexer.Lexeme(kind: .keyword(.let), range: range, trivia: trivia)

        @Test
        func `Lexer Lexeme init makes no allocation`() {
            Self.record("Lexer.Lexeme.init(kind:range:trivia:)", expected: 0) {
                Benchmark.consume(Lexer.Lexeme(kind: .keyword(.let), range: Self.range, trivia: Self.trivia))
            }
        }

        @Test
        func `Lexer Lexeme Trivia init makes no allocation`() {
            Self.record("Lexer.Lexeme.Trivia.init(leading:trailing:)", expected: 0) {
                Benchmark.consume(Lexer.Lexeme.Trivia(leading: .zero, trailing: Text.Count(Cardinal.one)))
            }
        }

        @Test
        func `Lexer Lexeme isAtEnd makes no allocation`() {
            Self.record("Lexer.Lexeme.isAtEnd", expected: 0) { Benchmark.consume(Self.lexeme.isAtEnd) }
        }

        @Test
        func `Lexer Lexeme token makes no allocation`() {
            Self.record("Lexer.Lexeme.token", expected: 0) { Benchmark.consume(Self.lexeme.token) }
        }

        @Test
        func `Lexer Scanner next makes no allocation`() {
            Self.record("Lexer.Scanner.next(diagnostics:)", expected: 0) {
                Self.spanning(Self.source) { span in
                    var scanner = Lexer.Scanner(span)
                    var diagnostics: [Lexer.Error] = []
                    Benchmark.consume(scanner.next(diagnostics: &diagnostics))
                    Benchmark.consume(diagnostics.isEmpty)
                }
            }
        }

        @Test
        func `Token Keyword init from UInt8 span makes no allocation`() {
            Self.record("Token.Keyword.init(_: Span<UInt8>)", expected: 0) {
                Self.keyword.withUnsafeBufferPointer { buffer in
                    Benchmark.consume(Token.Keyword(unsafe Span(_unsafeElements: buffer)))
                }
            }
        }

        @Test
        func `Token Keyword init from Byte span makes no allocation`() {
            Self.record("Token.Keyword.init(_: Span<Byte>)", expected: 0) {
                Self.spanning(Self.source) { span in
                    Benchmark.consume(Token.Keyword(span.extracting(0..<3)))
                }
            }
        }
    }
#endif
