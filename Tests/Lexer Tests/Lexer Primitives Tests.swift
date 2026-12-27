#if Token
    import Byte
    import Cardinal
    import Lexer
    import Ordinal
    import Testing
    import Text
    import Token

    enum `Lexer.Scanner Tests` {}

    extension `Lexer.Scanner Tests` {
        @Suite
        struct Test {

            private func kinds(
                from source: String
            ) -> (kinds: [Token.Kind], diagnostics: [Lexer.Error]) {
                let bytes: [Byte] = source.utf8.map(Byte.init(bitPattern:))
                return bytes.withUnsafeBufferPointer { buffer in
                    let span = unsafe Span(_unsafeElements: buffer)
                    var scanner = Lexer.Scanner(span)
                    var kinds: [Token.Kind] = []
                    var diagnostics: [Lexer.Error] = []
                    while let lexeme = scanner.next(diagnostics: &diagnostics) {
                        kinds.append(lexeme.kind)
                    }
                    return (kinds, diagnostics)
                }
            }

            @Test func `empty input`() {
                let (kinds, diagnostics) = kinds(from: "")
                #expect(kinds == [.endOfFile])
                #expect(diagnostics.isEmpty)
            }

            @Test func identifier() {
                let (kinds, _) = kinds(from: "foo")
                #expect(kinds == [.identifier, .endOfFile])
            }

            @Test func keyword() {
                let (kinds, _) = kinds(from: "let")
                #expect(kinds == [.keyword(.let), .endOfFile])
            }

            @Test func `every keyword's text is that keyword, and with another last character an identifier`() {
                let keywords = (UInt8.min...UInt8.max).compactMap(Token.Keyword.init(rawValue:))
                #expect(keywords.contains(.indirect))
                for keyword in keywords {
                    #expect(kinds(from: keyword.text).kinds == [.keyword(keyword), .endOfFile])
                    #expect(kinds(from: keyword.text.dropLast() + "0").kinds == [.identifier, .endOfFile])
                }
            }

            @Test func `a text of a keyword's length that is none is an identifier`() {
                for length in 1...16 {
                    #expect(kinds(from: String(repeating: "z", count: length)).kinds == [.identifier, .endOfFile])
                }
            }

            @Test func `a keyword reads the same from units and from bytes`() {
                let units: [UInt8] = Array("return".utf8)
                #expect(Token.Keyword(units.span) == .return)
                #expect(Token.Keyword(units.span.extracting(0..<3)) == nil)
                #expect(Token.Keyword(units.span.extracting(0..<0)) == nil)
                #expect(Token.Keyword(Span<Byte>()) == nil)
            }

            @Test func `multiple keywords`() {
                let (kinds, _) = kinds(from: "var x")
                #expect(kinds == [.keyword(.var), .identifier, .endOfFile])
            }

            @Test func wildcard() {
                let (kinds, _) = kinds(from: "_")
                #expect(kinds == [.wildcard, .endOfFile])
            }

            @Test func `identifier starting with underscore`() {
                let (kinds, _) = kinds(from: "_foo")
                #expect(kinds == [.identifier, .endOfFile])
            }

            @Test func `dollar identifier`() {
                let (kinds, _) = kinds(from: "$0")
                #expect(kinds == [.dollarIdentifier, .endOfFile])
            }

            @Test func `integer literal`() {
                let (kinds, _) = kinds(from: "42")
                #expect(kinds == [.integerLiteral, .endOfFile])
            }

            @Test func `integer with separators`() {
                let (kinds, _) = kinds(from: "1_000")
                #expect(kinds == [.integerLiteral, .endOfFile])
            }

            @Test func `hex literal`() {
                let (kinds, _) = kinds(from: "0xFF")
                #expect(kinds == [.integerLiteral, .endOfFile])
            }

            @Test func `binary literal`() {
                let (kinds, _) = kinds(from: "0b1010")
                #expect(kinds == [.integerLiteral, .endOfFile])
            }

            @Test func `octal literal`() {
                let (kinds, _) = kinds(from: "0o77")
                #expect(kinds == [.integerLiteral, .endOfFile])
            }

            @Test func `floating literal`() {
                let (kinds, _) = kinds(from: "3.14")
                #expect(kinds == [.floatingLiteral, .endOfFile])
            }

            @Test func `floating literal with exponent`() {
                let (kinds, _) = kinds(from: "1e10")
                #expect(kinds == [.floatingLiteral, .endOfFile])
            }

            @Test func `floating literal with a capital exponent`() {
                let (kinds, _) = kinds(from: "1E10")
                #expect(kinds == [.floatingLiteral, .endOfFile])
            }

            @Test func `floating literal with fraction and exponent`() {
                let (kinds, _) = kinds(from: "2.5e-3")
                #expect(kinds == [.floatingLiteral, .endOfFile])
            }

            @Test func `string literal`() {
                let (kinds, _) = kinds(from: #""hello""#)
                #expect(kinds == [.stringLiteral, .endOfFile])
            }

            @Test func `unterminated string`() {
                let (kinds, diagnostics) = kinds(from: #""hello"#)
                #expect(kinds == [.stringLiteral, .endOfFile])
                #expect(diagnostics.count == 1)
            }

            @Test func braces() {
                let (kinds, _) = kinds(from: "{}")
                #expect(kinds == [.leftBrace, .rightBrace, .endOfFile])
            }

            @Test func parens() {
                let (kinds, _) = kinds(from: "()")
                #expect(kinds == [.leftParen, .rightParen, .endOfFile])
            }

            @Test func arrow() {
                let (kinds, _) = kinds(from: "->")
                #expect(kinds == [.arrow, .endOfFile])
            }

            @Test func ellipsis() {
                let (kinds, _) = kinds(from: "...")
                #expect(kinds == [.ellipsis, .endOfFile])
            }

            @Test func `binary operator`() {
                let (kinds, _) = kinds(from: "+")
                #expect(kinds == [.binaryOperator, .endOfFile])
            }

            @Test func `an operator runs to the first character that is no operator's`() {
                let (kinds, _) = kinds(from: "+=x ..< +.")
                #expect(kinds == [.binaryOperator, .identifier, .period, .period, .binaryOperator, .binaryOperator, .endOfFile])
            }

            @Test func `line comment`() {
                let (kinds, diagnostics) = kinds(from: "// comment\nfoo")
                #expect(kinds == [.identifier, .endOfFile])
                #expect(diagnostics.isEmpty)
            }

            @Test func `block comment`() {
                let (kinds, diagnostics) = kinds(from: "/* comment */ foo")
                #expect(kinds == [.identifier, .endOfFile])
                #expect(diagnostics.isEmpty)
            }

            @Test func `nested block comment`() {
                let (kinds, diagnostics) = kinds(from: "/* /* nested */ */ foo")
                #expect(kinds == [.identifier, .endOfFile])
                #expect(diagnostics.isEmpty)
            }

            @Test func `unterminated block comment`() {
                let (kinds, diagnostics) = kinds(from: "/* unterminated")
                #expect(kinds == [.endOfFile])
                #expect(diagnostics.count == 1)
            }

            @Test func `leading trivia`() {
                let source = "  foo"
                let bytes: [Byte] = source.utf8.map(Byte.init(bitPattern:))
                bytes.withUnsafeBufferPointer { buffer in
                    let span = unsafe Span(_unsafeElements: buffer)
                    var scanner = Lexer.Scanner(span)
                    var diagnostics: [Lexer.Error] = []
                    let lexeme = scanner.next(diagnostics: &diagnostics)
                    #expect(lexeme?.kind == .identifier)
                    #expect(lexeme?.trivia.leading == Text.Count(Cardinal(2)))
                    #expect(lexeme?.token.kind == .identifier)
                    #expect(lexeme?.token.range == lexeme?.range)
                }
            }

            @Test func `trailing trivia`() {
                let source = "foo  \nbar"
                let bytes: [Byte] = source.utf8.map(Byte.init(bitPattern:))
                bytes.withUnsafeBufferPointer { buffer in
                    let span = unsafe Span(_unsafeElements: buffer)
                    var scanner = Lexer.Scanner(span)
                    var diagnostics: [Lexer.Error] = []
                    let lexeme = scanner.next(diagnostics: &diagnostics)
                    #expect(lexeme?.kind == .identifier)

                    #expect(lexeme?.trivia.trailing == Text.Count(Cardinal(2)))
                }
            }

            @Test func `location tracking`() {
                let source = "let\nx"
                let bytes: [Byte] = source.utf8.map(Byte.init(bitPattern:))
                bytes.withUnsafeBufferPointer { buffer in
                    let span = unsafe Span(_unsafeElements: buffer)
                    var scanner = Lexer.Scanner(span)
                    var diagnostics: [Lexer.Error] = []

                    let first = scanner.next(diagnostics: &diagnostics)
                    #expect(first?.kind == .keyword(.let))

                    let second = scanner.next(diagnostics: &diagnostics)
                    #expect(second?.kind == .identifier)
                    #expect(scanner.location.line == Text.Line.Number(2))
                }
            }

            private func locations(
                from source: String
            ) -> (incremental: Text.Location, recomputed: Text.Location?, lexeme: Text.Location?) {
                let bytes: [Byte] = source.utf8.map(Byte.init(bitPattern:))
                return bytes.withUnsafeBufferPointer { buffer in
                    let span = unsafe Span(_unsafeElements: buffer)
                    var scanner = Lexer.Scanner(span)
                    var diagnostics: [Lexer.Error] = []
                    var last: Lexer.Lexeme?
                    while let lexeme = scanner.next(diagnostics: &diagnostics), !lexeme.isAtEnd {
                        last = lexeme
                    }
                    return (
                        scanner.location,
                        scanner.location(at: scanner.position),
                        last.flatMap { scanner.location(at: $0.range.start) }
                    )
                }
            }

            @Test(arguments: [
                ("a\nbc", 1, 3), ("a\r\nbc", 1, 3), ("a\rbc", 1, 3),
                ("/*\n*/bc", 3, 5), ("/*\r\n*/bc", 3, 5), ("/*\r*/bc", 3, 5),
            ])
            func `location after a line break`(source: String, lexemeColumn: UInt, endColumn: UInt) {
                let (incremental, recomputed, lexeme) = locations(from: source)
                let end = Text.Location(line: Text.Line.Number(2), column: Text.Line.Column(Cardinal(endColumn)))
                #expect(incremental == end)
                #expect(recomputed == end)
                #expect(lexeme == Text.Location(line: Text.Line.Number(2), column: Text.Line.Column(Cardinal(lexemeColumn))))
            }

            @Test(arguments: ["0x", "0b", "0o", "0x_1", "0b2"])
            func `prefix without digits`(source: String) {
                let (kinds, diagnostics) = kinds(from: source)
                #expect(kinds.first == .integerLiteral)
                #expect(diagnostics == [.expectedDigitAfterPrefix(at: Text.Position(Ordinal(2)))])
            }

            @Test func `valid escape sequences`() {
                let (kinds, diagnostics) = kinds(from: #""\0\\\t\n\r\"\'\u{41}\(x)""#)
                #expect(kinds == [.stringLiteral, .endOfFile])
                #expect(diagnostics.isEmpty)
            }

            @Test func `invalid escape sequence`() {
                let (kinds, diagnostics) = kinds(from: #""a\qb""#)
                #expect(kinds == [.stringLiteral, .endOfFile])
                #expect(diagnostics == [.invalidEscapeSequence(at: Text.Position(Ordinal(2)))])
            }

            @Test func `escaped line break ends the string`() {
                let (kinds, diagnostics) = kinds(from: "\"a\\\nb")
                #expect(kinds == [.stringLiteral, .identifier, .endOfFile])
                #expect(
                    diagnostics == [
                        .invalidEscapeSequence(at: Text.Position(Ordinal(2))),
                        .unterminatedStringLiteral(at: Text.Position(Ordinal(0))),
                    ]
                )
            }

            @Test func `pound if`() {
                let (kinds, _) = kinds(from: "#if FOO")
                #expect(kinds == [.poundIf, .identifier, .endOfFile])
            }

            @Test func `pound else`() {
                let (kinds, _) = kinds(from: "#else")
                #expect(kinds == [.poundElse, .endOfFile])
            }

            @Test func `pound endif`() {
                let (kinds, _) = kinds(from: "#endif")
                #expect(kinds == [.poundEndif, .endOfFile])
            }

            @Test func `pound elseif`() {
                let (kinds, _) = kinds(from: "#elseif BAR")
                #expect(kinds == [.poundElseif, .identifier, .endOfFile])
            }

            @Test func `bare pound`() {
                let (kinds, _) = kinds(from: "#foo")
                #expect(kinds == [.pound, .identifier, .endOfFile])
            }

            @Test func `unknown character`() {
                let (kinds, diagnostics) = kinds(from: "§")

                #expect(kinds.contains(.unknown))
                #expect(!diagnostics.isEmpty)
            }

            @Test func `simple declaration`() {
                let (kinds, _) = kinds(from: "let x = 42")
                #expect(
                    kinds == [
                        .keyword(.let),
                        .identifier,
                        .equal,
                        .integerLiteral,
                        .endOfFile,
                    ]
                )
            }

            @Test func `function signature`() {
                let (kinds, _) = kinds(from: "func f() -> Int")
                #expect(
                    kinds == [
                        .keyword(.func),
                        .identifier,
                        .leftParen,
                        .rightParen,
                        .arrow,
                        .identifier,
                        .endOfFile,
                    ]
                )
            }

            private func texts(from source: String) -> [String] {
                let bytes: [Byte] = source.utf8.map(Byte.init(bitPattern:))
                return bytes.withUnsafeBufferPointer { buffer in
                    let span = unsafe Span(_unsafeElements: buffer)
                    var scanner = Lexer.Scanner(span)
                    var diagnostics: [Lexer.Error] = []
                    var texts: [String] = []
                    while let lexeme = scanner.next(diagnostics: &diagnostics) {
                        let range = Int(bitPattern: lexeme.range.start)..<Int(bitPattern: lexeme.range.end)
                        texts.append(String(decoding: bytes[range].map(\.underlying), as: UTF8.self))
                    }
                    return texts
                }
            }

            private func scanning<Result>(
                _ source: String,
                _ body: (inout Lexer.Scanner) -> Result
            ) -> Result {
                let bytes: [Byte] = source.utf8.map(Byte.init(bitPattern:))
                return bytes.withUnsafeBufferPointer { buffer in
                    let span = unsafe Span(_unsafeElements: buffer)
                    var scanner = Lexer.Scanner(span)
                    return body(&scanner)
                }
            }

            @Test(arguments: [
                ("[", Token.Kind.leftBracket), ("]", .rightBracket), ("{", .leftBrace), ("}", .rightBrace),
                ("(", .leftParen), (")", .rightParen), (":", .colon), (";", .semicolon), (",", .comma),
                ("@", .atSign), ("\\", .backslash), ("`", .backtick), ("~", .tilde), ("&", .ampersand),
                ("=", .equal), ("!", .exclamationMark), ("?", .questionMark), (".", .period), ("#", .pound),
                ("...", .ellipsis), ("->", .arrow), ("-", .binaryOperator), ("/", .binaryOperator),
                ("+", .binaryOperator), ("$12", .dollarIdentifier), ("_", .wildcard), ("__", .identifier),
                ("#if", .poundIf), ("#else", .poundElse), ("#elseif", .poundElseif), ("#endif", .poundEndif),
            ])
            func `each mark is one token over its own characters`(text: String, kind: Token.Kind) {
                #expect(kinds(from: text).kinds == [kind, .endOfFile])
                #expect(texts(from: " \(text) \n") == [text, ""])
            }

            @Test(arguments: [
                ("0", Token.Kind.integerLiteral), ("09", .integerLiteral), ("0.5", .floatingLiteral),
                ("0x1F_a0", .integerLiteral), ("0XaF", .integerLiteral), ("0b1_01", .integerLiteral), ("0B1", .integerLiteral),
                ("0o17", .integerLiteral), ("0O7", .integerLiteral), ("1__0_", .integerLiteral), ("1_0.2_5", .floatingLiteral),
                ("1e+5", .floatingLiteral), ("1e-5", .floatingLiteral), ("1E5", .floatingLiteral), ("1.5e7", .floatingLiteral),
            ])
            func `a number is one token over all its digits`(text: String, kind: Token.Kind) {
                #expect(kinds(from: text).kinds == [kind, .endOfFile])
                #expect(kinds(from: text).diagnostics.isEmpty)
                #expect(texts(from: text) == [text, ""])
            }

            @Test(arguments: [
                ("1.x", ["1", ".", "x", ""]), ("1.", ["1", ".", ""]), ("1...2", ["1", "...", "2", ""]),
                ("0b12", ["0b1", "2", ""]), ("0o78", ["0o7", "8", ""]), ("0xg", ["0x", "g", ""]),
                ("a..b", ["a", ".", ".", "b", ""]), ("-x", ["-", "x", ""]), ("a->b", ["a", "->", "b", ""]),
                ("1e*2", ["1e", "*", "2", ""]), ("$0a", ["$0", "a", ""]),
                ("#iffy", ["#", "iffy", ""]), ("#fi", ["#", "fi", ""]), ("#elsa", ["#", "elsa", ""]),
                ("#ends", ["#", "ends", ""]), ("#elseit", ["#", "elseit", ""]),
                (#""a\"b" c"#, [#""a\"b""#, "c", ""]), (#""\u{41}""#, [#""\u{41}""#, ""]),
            ])
            func `a token ends where its own characters end`(source: String, expected: [String]) {
                #expect(texts(from: source) == expected)
            }

            @Test(arguments: ["/*/", "/* /*/ */", "/**", "/*\r", "/* *", "/* /"])
            func `an open comment is reported where it starts`(comment: String) {
                let (kinds, diagnostics) = kinds(from: "a \(comment)")
                #expect(kinds == [.identifier, .endOfFile])
                #expect(diagnostics == [.unterminatedBlockComment(at: Text.Position(Ordinal(2)))])
            }

            @Test(arguments: ["/**/x", "/*/**/*/x", "/***/x", "//\nx", "// a\rx", "//*\nx", "\t\u{0B}\u{0C} x"])
            func `what precedes a token is counted up to its first character`(source: String) {
                let (kinds, diagnostics) = kinds(from: source)
                #expect(kinds == [.identifier, .endOfFile])
                #expect(diagnostics.isEmpty)
                #expect(texts(from: source) == ["x", ""])
            }

            @Test(arguments: [("\"\\", 1), (#""\u41""#, 1), (#""ab\x""#, 3)])
            func `an escape that is none is reported at its backslash`(source: String, offset: UInt) {
                let error = Lexer.Error.invalidEscapeSequence(at: Text.Position(Ordinal(offset)))
                let open = Lexer.Error.unterminatedStringLiteral(at: Text.Position(Ordinal(0)))
                #expect(kinds(from: source).diagnostics == (source == "\"\\" ? [open] : [error]))
                #expect(texts(from: source) == [source, ""])
            }

            @Test
            func `an unknown character is one byte, reported where it stands`() {
                let (kinds, diagnostics) = kinds(from: "a §")
                #expect(kinds == [.identifier, .unknown, .unknown, .endOfFile])
                #expect(diagnostics == [2, 3].map { .invalidCharacter(at: Text.Position(Ordinal(UInt($0)))) })
            }

            @Test
            func `a scanner stays at the end of its bytes`() {
                scanning("a\n") { scanner in
                    #expect(scanner.consume()?.underlying == 0x61)
                    scanner.newline()
                    let end = Text.Position(Ordinal(2))
                    let location = Text.Location(line: 2, column: Text.Line.Column(Cardinal.one))
                    #expect(scanner.location == location)
                    scanner.advance()
                    scanner.newline()
                    #expect(scanner.consume() == nil)
                    #expect(scanner.peek() == nil)
                    #expect(scanner.isAtEnd == true)
                    #expect(scanner.position == end)
                    #expect(scanner.location == location)
                }
            }

            @Test
            func `a scanner looks ahead as far as its bytes go`() {
                scanning("abc") { scanner in
                    #expect(scanner.peek(at: .zero)?.underlying == 0x61)
                    #expect(scanner.peek(at: Text.Count(Cardinal(2)))?.underlying == 0x63)
                    #expect(scanner.peek(at: Text.Count(Cardinal(3))) == nil)
                    scanner.advance()
                    #expect(scanner.peek(at: .one)?.underlying == 0x63)
                    #expect(scanner.peek(at: Text.Count(Cardinal(2))) == nil)
                    #expect(scanner.peek(at: Text.Count(Cardinal(UInt(Int.max)))) == nil)
                    #expect(scanner.peek(at: Text.Count(Cardinal(UInt.max))) == nil)
                    scanner.advance()
                    scanner.advance()
                    #expect(scanner.peek(at: .zero) == nil)
                }
            }

            @Test
            func `an extract holds the bytes the scanner passed since a position`() {
                func extract(_ steps: Int, from start: UInt) -> [UInt8] {
                    scanning("abcd") { scanner in
                        for _ in 0..<steps { scanner.advance() }
                        let passed = scanner.extract(from: Text.Position(Ordinal(start)))
                        var bytes: [UInt8] = []
                        for index in passed.indices { bytes.append(passed[index].underlying) }
                        return bytes
                    }
                }
                #expect(extract(3, from: 1) == [0x62, 0x63])
                #expect(extract(4, from: 0) == [0x61, 0x62, 0x63, 0x64])
                #expect(extract(3, from: 3) == [])
                #expect(extract(3, from: 4) == [])
                #expect(extract(3, from: UInt.max) == [])
            }

            @Test
            func `a position past the bytes has no location`() {
                scanning("a\nb") { scanner in
                    let end = Text.Location(line: 2, column: Text.Line.Column(Cardinal(2)))
                    #expect(scanner.location(at: Text.Position(Ordinal(3))) == end)
                    #expect(scanner.location(at: Text.Position(Ordinal(4))) == nil)
                    #expect(scanner.location(at: Text.Position(Ordinal(UInt.max))) == nil)
                }
            }
        }
    }
#endif
