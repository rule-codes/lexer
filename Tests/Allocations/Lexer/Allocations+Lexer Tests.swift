#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Byte
    import Lexer
    import Testing
    import Text

    extension Allocations {
        // WHY: set once and never mutated.
        nonisolated(unsafe) static let brackets: [Byte] = "[ [] ]".utf8.map(Byte.init(bitPattern:))

        // WHY: set once and never mutated.
        nonisolated(unsafe) static let text: [Byte] = "ab\ncd".utf8.map(Byte.init(bitPattern:))

        // WHY: set once and never mutated.
        nonisolated(unsafe) static let position = Lexer.Position(
            offset: Text.Position(Ordinal(3)),
            location: Text.Location(line: Text.Line.Number(2), column: Text.Line.Column(Cardinal.one))
        )

        static func spanning(_ bytes: [Byte], _ body: (borrowing Span<Byte>) -> Void) {
            bytes.withUnsafeBufferPointer { buffer in body(unsafe Span(_unsafeElements: buffer)) }
        }

        @Test
        func `Lexer Pull Assemble from makes no allocation`() {
            Self.record("Lexer.Pull.Assemble.from(_:strategy:)", expected: 0) {
                Self.spanning(Self.brackets) { span in
                    var stream = Lexer.Pull.Stream<Bracket>(span)
                    do { Benchmark.consume(try Lexer.Pull.Assemble.from(&stream, strategy: Bracket.Count.self)) } catch {}
                }
            }
        }

        @Test
        func `Lexer Pull Stream consume makes no allocation`() {
            Self.record("Lexer.Pull.Stream.consume(via:)", expected: 0) {
                Self.spanning(Self.brackets) { span in
                    var stream = Lexer.Pull.Stream<Bracket>(span)
                    do { Benchmark.consume(try stream.consume(via: Bracket.Count.consume(bytes:limit:))) } catch {}
                }
            }
        }

        @Test
        func `Lexer Pull Stream init makes no allocation`() {
            Self.record("Lexer.Pull.Stream.init(_:limit:)", expected: 0) {
                Self.spanning(Self.brackets) { span in
                    let stream = Lexer.Pull.Stream<Bracket>(span, limit: Cardinal(4))
                    Benchmark.consume(stream.isPristine)
                }
            }
        }

        @Test
        func `Lexer Pull Stream isConsumed makes no allocation`() {
            Self.record("Lexer.Pull.Stream.isConsumed", expected: 0) {
                Self.spanning(Self.brackets) { span in
                    let stream = Lexer.Pull.Stream<Bracket>(span)
                    Benchmark.consume(stream.isConsumed)
                }
            }
        }

        @Test
        func `Lexer Pull Stream isPristine makes no allocation`() {
            Self.record("Lexer.Pull.Stream.isPristine", expected: 0) {
                Self.spanning(Self.brackets) { span in
                    let stream = Lexer.Pull.Stream<Bracket>(span)
                    Benchmark.consume(stream.isPristine)
                }
            }
        }

        @Test
        func `Lexer Pull Stream next makes no allocation`() {
            Self.record("Lexer.Pull.Stream.next()", expected: 0) {
                Self.spanning(Self.brackets) { span in
                    var stream = Lexer.Pull.Stream<Bracket>(span)
                    do { Benchmark.consume(try stream.next()) } catch {}
                }
            }
        }

        @Test
        func `Lexer Pull Stream peek makes no allocation`() {
            Self.record("Lexer.Pull.Stream.peek()", expected: 0) {
                Self.spanning(Self.brackets) { span in
                    var stream = Lexer.Pull.Stream<Bracket>(span)
                    Benchmark.consume(stream.peek())
                }
            }
        }

        @Test
        func `Lexer Pull Stream position makes no allocation`() {
            Self.record("Lexer.Pull.Stream.position", expected: 0) {
                Self.spanning(Self.brackets) { span in
                    let stream = Lexer.Pull.Stream<Bracket>(span)
                    Benchmark.consume(stream.position)
                }
            }
        }

        @Test
        func `Lexer Pull Stream position at makes no allocation`() {
            Self.record("Lexer.Pull.Stream.position(at:)", expected: 0) {
                Self.spanning(Self.brackets) { span in
                    let stream = Lexer.Pull.Stream<Bracket>(span)
                    Benchmark.consume(stream.position(at: Text.Position(Ordinal(2))))
                }
            }
        }

        @Test
        func `Lexer Pull Stream skip makes no allocation`() {
            Self.record("Lexer.Pull.Stream.skip()", expected: 0) {
                Self.spanning(Self.brackets) { span in
                    var stream = Lexer.Pull.Stream<Bracket>(span)
                    do { Benchmark.consume(try stream.skip()) } catch {}
                }
            }
        }

        @Test
        func `Lexer Pull Stream touch makes no allocation`() {
            Self.record("Lexer.Pull.Stream.touch()", expected: 0) {
                Self.spanning(Self.brackets) { span in
                    var stream = Lexer.Pull.Stream<Bracket>(span)
                    stream.touch()
                    Benchmark.consume(stream.isPristine)
                }
            }
        }

        @Test
        func `Lexer Pull Tokens initial makes no allocation`() {
            Self.record("Lexer.Pull.Tokens.initial()", expected: 0) { Benchmark.consume(Bracket.initial()) }
        }

        @Test
        func `Lexer Classify isBinaryDigit makes no allocation`() {
            Self.record("Lexer.Classify.isBinaryDigit(_:)", expected: 0) { Benchmark.consume(Lexer.Classify.isBinaryDigit(Self.text[0])) }
        }

        @Test
        func `Lexer Classify isDecimalDigit makes no allocation`() {
            Self.record("Lexer.Classify.isDecimalDigit(_:)", expected: 0) { Benchmark.consume(Lexer.Classify.isDecimalDigit(Self.text[0])) }
        }

        @Test
        func `Lexer Classify isHexDigit makes no allocation`() {
            Self.record("Lexer.Classify.isHexDigit(_:)", expected: 0) { Benchmark.consume(Lexer.Classify.isHexDigit(Self.text[0])) }
        }

        @Test
        func `Lexer Classify isHorizontalWhitespace makes no allocation`() {
            Self.record("Lexer.Classify.isHorizontalWhitespace(_:)", expected: 0) {
                Benchmark.consume(Lexer.Classify.isHorizontalWhitespace(Self.text[0]))
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `Lexer Classify isIdentifierContinuation makes no allocation`() {
            Self.record("Lexer.Classify.isIdentifierContinuation(_:)", expected: 0) {
                Benchmark.consume(Lexer.Classify.isIdentifierContinuation(Self.text[0]))
            }
        }

        @Test
        func `Lexer Classify isIdentifierStart makes no allocation`() {
            Self.record("Lexer.Classify.isIdentifierStart(_:)", expected: 0) { Benchmark.consume(Lexer.Classify.isIdentifierStart(Self.text[0])) }
        }

        @Test
        func `Lexer Classify isNewline makes no allocation`() {
            Self.record("Lexer.Classify.isNewline(_:)", expected: 0) { Benchmark.consume(Lexer.Classify.isNewline(Self.text[2])) }
        }

        @Test
        func `Lexer Classify isOctalDigit makes no allocation`() {
            Self.record("Lexer.Classify.isOctalDigit(_:)", expected: 0) { Benchmark.consume(Lexer.Classify.isOctalDigit(Self.text[0])) }
        }

        @Test(.timeLimit(.minutes(1)))
        func `Lexer Classify isOperatorContinuation makes no allocation`() {
            Self.record("Lexer.Classify.isOperatorContinuation(_:)", expected: 0) {
                Benchmark.consume(Lexer.Classify.isOperatorContinuation(Self.text[0]))
            }
        }

        @Test
        func `Lexer Classify isOperatorStart makes no allocation`() {
            Self.record("Lexer.Classify.isOperatorStart(_:)", expected: 0) { Benchmark.consume(Lexer.Classify.isOperatorStart(Self.text[0])) }
        }

        @Test
        func `Lexer Position init makes no allocation`() {
            Self.record("Lexer.Position.init(offset:location:)", expected: 0) {
                Benchmark.consume(Lexer.Position(offset: Self.position.offset, location: Self.position.location))
            }
        }

        @Test
        func `Lexer Position description makes at most one allocation`() {
            Self.record("Lexer.Position.description", expected: 1) { Benchmark.consume(Self.position.description) }
        }

        @Test
        func `Lexer Scanner init makes no allocation`() {
            Self.record("Lexer.Scanner.init(_:)", expected: 0) {
                Self.spanning(Self.text) { span in
                    let scanner = Lexer.Scanner(span)
                    Benchmark.consume(scanner.isAtEnd)
                }
            }
        }

        @Test
        func `Lexer Scanner advance makes no allocation`() {
            Self.record("Lexer.Scanner.advance()", expected: 0) {
                Self.spanning(Self.text) { span in
                    var scanner = Lexer.Scanner(span)
                    scanner.advance()
                    Benchmark.consume(scanner.position)
                }
            }
        }

        @Test
        func `Lexer Scanner advance by makes no allocation`() {
            Self.record("Lexer.Scanner.advance(by:)", expected: 0) {
                Self.spanning(Self.text) { span in
                    var scanner = Lexer.Scanner(span)
                    scanner.advance(by: Text.Count(Cardinal(2)))
                    Benchmark.consume(scanner.position)
                }
            }
        }

        @Test
        func `Lexer Scanner consume makes no allocation`() {
            Self.record("Lexer.Scanner.consume()", expected: 0) {
                Self.spanning(Self.text) { span in
                    var scanner = Lexer.Scanner(span)
                    Benchmark.consume(scanner.consume())
                }
            }
        }

        @Test
        func `Lexer Scanner extract makes no allocation`() {
            Self.record("Lexer.Scanner.extract(from:to:)", expected: 0) {
                Self.spanning(Self.text) { span in
                    let scanner = Lexer.Scanner(span)
                    Benchmark.consume(scanner.extract(from: Text.Position(Ordinal(1)), to: Text.Position(Ordinal(3))).count)
                }
            }
        }

        @Test
        func `Lexer Scanner isAtEnd makes no allocation`() {
            Self.record("Lexer.Scanner.isAtEnd", expected: 0) {
                Self.spanning(Self.text) { span in
                    let scanner = Lexer.Scanner(span)
                    Benchmark.consume(scanner.isAtEnd)
                }
            }
        }

        @Test
        func `Lexer Scanner location makes no allocation`() {
            Self.record("Lexer.Scanner.location", expected: 0) {
                Self.spanning(Self.text) { span in
                    var scanner = Lexer.Scanner(span)
                    scanner.advance(by: Text.Count(Cardinal(3)))
                    scanner.newline(at: Text.Position(Ordinal(2)))
                    Benchmark.consume(scanner.location)
                }
            }
        }

        @Test
        func `Lexer Scanner location at makes no allocation`() {
            Self.record("Lexer.Scanner.location(at:)", expected: 0) {
                Self.spanning(Self.text) { span in
                    let scanner = Lexer.Scanner(span)
                    Benchmark.consume(scanner.location(at: Text.Position(Ordinal(4))))
                }
            }
        }

        @Test
        func `Lexer Scanner newline makes no allocation`() {
            Self.record("Lexer.Scanner.newline(at:)", expected: 0) {
                Self.spanning(Self.text) { span in
                    var scanner = Lexer.Scanner(span)
                    scanner.advance(by: Text.Count(Cardinal(3)))
                    scanner.newline(at: Text.Position(Ordinal(2)))
                    Benchmark.consume(scanner.position)
                }
            }
        }

        @Test
        func `Lexer Scanner peek makes no allocation`() {
            Self.record("Lexer.Scanner.peek()", expected: 0) {
                Self.spanning(Self.text) { span in
                    let scanner = Lexer.Scanner(span)
                    Benchmark.consume(scanner.peek())
                }
            }
        }

        @Test
        func `Lexer Scanner peek at makes no allocation`() {
            Self.record("Lexer.Scanner.peek(at:)", expected: 0) {
                Self.spanning(Self.text) { span in
                    let scanner = Lexer.Scanner(span)
                    Benchmark.consume(scanner.peek(at: Text.Count(Cardinal.one)))
                }
            }
        }

        @Test
        func `Lexer Scanner position makes no allocation`() {
            Self.record("Lexer.Scanner.position", expected: 0) {
                Self.spanning(Self.text) { span in
                    let scanner = Lexer.Scanner(span)
                    Benchmark.consume(scanner.position)
                }
            }
        }
    }
#endif
