public import ASCII
public import Byte
public import Difference
public import Ordinal
import Span
public import Text

#if Token
    public import Token
#endif

extension Lexer {

    // UNFROZEN: the scanner's state gains fields as the lexer grows.
    @safe
    public struct Scanner: ~Copyable, ~Escapable {
        @usableFromInline
        internal var offset: Int

        @usableFromInline
        internal let source: Swift::Span<Byte>

        @usableFromInline
        internal var hasEmittedEndOfFile: Bool

        @usableFromInline
        internal var tracker: Text.Location.Tracker

        @inlinable
        @_lifetime(borrow source)
        public init(_ source: borrowing Swift::Span<Byte>) {
            self.source = copy source

            self.offset = 0
            self.hasEmittedEndOfFile = false
            self.tracker = Text.Location.Tracker()
        }
    }
}

extension Lexer.Scanner {

    @inlinable
    public var position: Text.Position { Text.Position(_unchecked: Ordinal(UInt(offset))) }

    @inlinable
    public var location: Text.Location {
        let location: Text.Location
        do throws(Text.Location.Tracker.Error) {
            location = try tracker.location(at: position)
        } catch {
            preconditionFailure()
        }
        return location
    }

    @inlinable
    public func location(at position: Text.Position) -> Text.Location? {
        guard let end = Int(exactly: position), end <= source.count else { return nil }
        var scanner = Lexer.Scanner(source)
        while scanner.offset < end, let byte = scanner.peek() {
            if byte == .ascii.lf || (byte == .ascii.cr && scanner.peek(at: .one) != .ascii.lf) {
                scanner.newline()
            } else {
                scanner.advance()
            }
        }
        return scanner.location
    }

    @inlinable
    public var isAtEnd: Bool { offset == source.count }

    @inlinable
    public func peek() -> Byte? { offset < source.count ? source[offset] : nil }

    @inlinable
    public func peek(at distance: Text.Count) -> Byte? {
        guard let distance = Int(exactly: distance),
            distance >= 0, offset < source.count, distance < source.count - offset
        else { return nil }
        return source[offset + distance]
    }

    @inlinable
    @_lifetime(self: copy self)
    public mutating func advance() {
        if offset < source.count { offset += 1 }
    }

    @inlinable
    @_lifetime(self: copy self)
    public mutating func consume() -> Byte? {
        guard let byte = peek() else { return nil }
        advance()
        return byte
    }

    @inlinable
    @_lifetime(self: copy self)
    public mutating func newline() {
        guard offset < source.count else { return }
        do throws(Text.Location.Tracker.Error) {
            try tracker.newline(at: position)
        } catch {
            preconditionFailure()
        }
        offset += 1
    }

    @inlinable
    @inline(__always)
    @_lifetime(borrow self)
    public func extract(from start: Text.Position) -> Swift::Span<Byte> {
        guard let start = Int(exactly: start), start < offset, offset <= source.count else {
            return Swift::Span()
        }
        return source.extracting(start..<offset)
    }
}

extension Lexer.Scanner {

    @inlinable
    @inline(__always)
    package func range(
        from start: Text.Position,
        to end: Text.Position
    ) -> Text.Range {
        let range: Text.Range
        do throws(Text.Range.Error) {
            range = try Text.Range(start: start, end: end)
        } catch {
            preconditionFailure()
        }
        return range
    }

    @inlinable
    @inline(__always)
    package func distance(
        from start: Text.Position,
        to end: Text.Position
    ) -> Text.Count {

        return (end - start).magnitude.map { $0.value }
    }
}

#if Token
    extension Lexer.Scanner {

        @inlinable
        @_lifetime(self: copy self)
        public mutating func next(
            diagnostics: inout [Lexer.Error]
        ) -> Lexer.Lexeme? {
            guard !hasEmittedEndOfFile else { return nil }

            let leadingStart = position
            leading(diagnostics: &diagnostics)
            let leadingLength = distance(from: leadingStart, to: position)

            guard let first = peek() else {
                hasEmittedEndOfFile = true
                return Lexer.Lexeme(
                    kind: .endOfFile,
                    range: range(from: position, to: position),
                    trivia: Lexer.Lexeme.Trivia(leading: leadingLength, trailing: .zero)
                )
            }

            let tokenStart = position
            let kind = token(from: first, diagnostics: &diagnostics)
            let tokenEnd = position

            let trailingStart = position
            trailing()
            let trailingLength = distance(from: trailingStart, to: position)

            return Lexer.Lexeme(
                kind: kind,
                range: range(from: tokenStart, to: tokenEnd),
                trivia: Lexer.Lexeme.Trivia(leading: leadingLength, trailing: trailingLength)
            )
        }
    }
#endif

extension Lexer.Scanner {

    @inlinable
    @_lifetime(self: copy self)
    package mutating func leading(
        diagnostics: inout [Lexer.Error]
    ) {
        while let b = peek() {
            switch b {
            case .ascii.space, .ascii.tab, .ascii.vtab, .ascii.ff:
                advance()

            case .ascii.cr:
                if peek(at: .one) == .ascii.lf {
                    advance()
                }
                newline()

            case .ascii.lf:
                newline()

            case .ascii.slash:
                if peek(at: .one) == .ascii.slash {
                    while let c = peek() {
                        if c == .ascii.lf || c == .ascii.cr { break }
                        advance()
                    }
                } else if peek(at: .one) == .ascii.asterisk {
                    comment(diagnostics: &diagnostics)
                } else {
                    return
                }

            default:
                return
            }
        }
    }

    @inlinable
    @inline(__always)
    @_lifetime(self: copy self)
    package mutating func trailing() {
        while let b = peek() {
            guard b == .ascii.space || b == .ascii.tab else { return }
            advance()
        }
    }

    @inlinable
    @_lifetime(self: copy self)
    package mutating func comment(
        diagnostics: inout [Lexer.Error]
    ) {
        let start = position
        advance()
        advance()
        var depth = Cardinal.one

        while depth > .zero, let b = peek() {
            if b == .ascii.slash && peek(at: .one) == .ascii.asterisk {
                advance()
                advance()
                depth = depth.add.saturating(.one)
            } else if b == .ascii.asterisk && peek(at: .one) == .ascii.slash {
                advance()
                advance()
                depth = depth.subtract.saturating(.one)
            } else if b == .ascii.cr {
                if peek(at: .one) == .ascii.lf {
                    advance()
                }
                newline()
            } else if b == .ascii.lf {
                newline()
            } else {
                advance()
            }
        }

        if depth > .zero {
            diagnostics.append(.unterminatedBlockComment(at: start))
        }
    }
}

#if Token
    extension Lexer.Scanner {

        @inlinable
        @_lifetime(self: copy self)
        package mutating func token(
            from b: Byte,
            diagnostics: inout [Lexer.Error]
        ) -> Token.Kind {
            if Lexer.Classify.isIdentifierStart(b) {
                return identifier(from: b)
            }
            if b == .ascii.dollarSign {
                return dollar()
            }
            if Lexer.Classify.isDecimalDigit(b) {
                return number(from: b, diagnostics: &diagnostics)
            }

            switch b {
            case .ascii.quotationMark:
                return string(diagnostics: &diagnostics)

            case .ascii.hyphen:
                if peek(at: .one) == .ascii.greaterThanSign {
                    advance()
                    advance()
                    return .arrow
                }
                return `operator`()

            case .ascii.period:
                if peek(at: .one) == .ascii.period
                    && peek(at: Text.Count(Cardinal(2))) == .ascii.period
                {
                    advance()
                    advance()
                    advance()
                    return .ellipsis
                }
                advance()
                return .period

            case .ascii.leftBrace:
                advance()
                return .leftBrace

            case .ascii.rightBrace:
                advance()
                return .rightBrace

            case .ascii.leftParenthesis:
                advance()
                return .leftParen

            case .ascii.rightParenthesis:
                advance()
                return .rightParen

            case .ascii.leftBracket:
                advance()
                return .leftBracket

            case .ascii.rightBracket:
                advance()
                return .rightBracket

            case .ascii.colon:
                advance()
                return .colon

            case .ascii.semicolon:
                advance()
                return .semicolon

            case .ascii.comma:
                advance()
                return .comma

            case .ascii.commercialAt:
                advance()
                return .atSign

            case .ascii.numberSign: return directive()

            case .ascii.backslash:
                advance()
                return .backslash

            case .ascii.leftSingleQuotationMark:
                advance()
                return .backtick

            case .ascii.tilde:
                advance()
                return .tilde

            case .ascii.ampersand:
                advance()
                return .ampersand

            case .ascii.equalsSign:
                advance()
                return .equal

            case .ascii.exclamationPoint:
                advance()
                return .exclamationMark

            case .ascii.questionMark:
                advance()
                return .questionMark

            case _ where Lexer.Classify.isOperatorStart(b):
                return `operator`()

            default:
                diagnostics.append(.invalidCharacter(at: position))
                advance()
                return .unknown
            }
        }
    }

    extension Lexer.Scanner {

        @inlinable
        @_lifetime(self: copy self)
        package mutating func identifier(from first: Byte) -> Token.Kind {
            let start = position
            advance()
            while let b = peek(), Lexer.Classify.isIdentifierContinuation(b) {
                advance()
            }

            if first == .ascii.underline && extract(from: start).count == 1 { return .wildcard }

            return Token.Keyword(extract(from: start)).map { .keyword($0) } ?? .identifier
        }

        @inlinable
        @_lifetime(self: copy self)
        package mutating func dollar() -> Token.Kind {
            advance()
            while let b = peek(), Lexer.Classify.isDecimalDigit(b) {
                advance()
            }
            return .dollarIdentifier
        }

        @inlinable
        @_lifetime(self: copy self)
        package mutating func number(
            from first: Byte,
            diagnostics: inout [Lexer.Error]
        ) -> Token.Kind {
            var isFloat = false

            if first == .ascii.`0`, let next = peek(at: .one) {
                switch next {
                case .ascii.x, .ascii.X:
                    return prefixed(Lexer.Classify.isHexDigit, diagnostics: &diagnostics)

                case .ascii.b, .ascii.B:
                    return prefixed(Lexer.Classify.isBinaryDigit, diagnostics: &diagnostics)

                case .ascii.o, .ascii.O:
                    return prefixed(Lexer.Classify.isOctalDigit, diagnostics: &diagnostics)

                default: break
                }
            }

            digits(Lexer.Classify.isDecimalDigit)

            if peek() == .ascii.period, let d = peek(at: .one), Lexer.Classify.isDecimalDigit(d) {
                advance()
                digits(Lexer.Classify.isDecimalDigit)
                isFloat = true
            }

            if let b = peek(), b == .ascii.e || b == .ascii.E {
                advance()
                if let sign = peek(), sign == .ascii.plus || sign == .ascii.hyphen { advance() }
                digits(Lexer.Classify.isDecimalDigit)
                isFloat = true
            }

            return isFloat ? .floatingLiteral : .integerLiteral
        }

        @inlinable
        @_lifetime(self: copy self)
        package mutating func prefixed(
            _ predicate: (Byte) -> Bool,
            diagnostics: inout [Lexer.Error]
        ) -> Token.Kind {
            advance()
            advance()
            guard let b = peek(), predicate(b) else {
                diagnostics.append(.expectedDigitAfterPrefix(at: position))
                return .integerLiteral
            }
            digits(predicate)
            return .integerLiteral
        }

        @inlinable
        @_lifetime(self: copy self)
        package mutating func digits(
            _ predicate: (Byte) -> Bool
        ) {
            while let b = peek(), predicate(b) {
                advance()
            }
            while peek() == .ascii.underline {
                advance()
                while let b = peek(), predicate(b) {
                    advance()
                }
            }
        }

        @inlinable
        @_lifetime(self: copy self)
        package mutating func directive() -> Token.Kind {
            advance()

            let after = offset
            let start = position
            while let b = peek(), Lexer.Classify.isIdentifierContinuation(b) { advance() }

            let kind: Token.Kind? = extract(from: start)
                .withUnsafeBufferPointer { buf -> Token.Kind? in
                    guard let p = buf.baseAddress else { return nil }
                    switch buf.count {
                    case 2 where unsafe p[0] == .ascii.i && p[1] == .ascii.f:
                        return .poundIf

                    case 4
                    where unsafe p[0] == .ascii.e && p[1] == .ascii.l
                        && p[2] == .ascii.s && p[3] == .ascii.e:
                        return .poundElse

                    case 5
                    where unsafe p[0] == .ascii.e && p[1] == .ascii.n
                        && p[2] == .ascii.d && p[3] == .ascii.i
                        && p[4] == .ascii.f:
                        return .poundEndif

                    case 6
                    where unsafe p[0] == .ascii.e && p[1] == .ascii.l
                        && p[2] == .ascii.s && p[3] == .ascii.e
                        && p[4] == .ascii.i && p[5] == .ascii.f:
                        return .poundElseif

                    default:
                        return nil
                    }
                }

            guard let kind else {
                offset = after
                return .pound
            }
            return kind
        }

        @inlinable
        @_lifetime(self: copy self)
        package mutating func string(
            diagnostics: inout [Lexer.Error]
        ) -> Token.Kind {
            let start = position
            advance()

            while let b = peek() {
                switch b {
                case .ascii.quotationMark:
                    advance()
                    return .stringLiteral

                case .ascii.backslash:
                    let escape = position
                    advance()
                    guard let escaped = peek() else { break }
                    switch escaped {
                    case .ascii.backslash, .ascii.quotationMark:
                        advance()

                    case .ascii.`0`, .ascii.t, .ascii.n, .ascii.r, .ascii.apostrophe, .ascii.leftParenthesis:
                        break

                    case .ascii.u where peek(at: .one) == .ascii.leftBrace:
                        break

                    default:
                        diagnostics.append(.invalidEscapeSequence(at: escape))
                    }

                case .ascii.lf, .ascii.cr:
                    diagnostics.append(.unterminatedStringLiteral(at: start))
                    return .stringLiteral

                default:
                    advance()
                }
            }

            diagnostics.append(.unterminatedStringLiteral(at: start))
            return .stringLiteral
        }

        @inlinable
        @_lifetime(self: copy self)
        package mutating func `operator`() -> Token.Kind {
            advance()
            while let b = peek(), Lexer.Classify.isOperatorContinuation(b) {
                advance()
            }
            return .binaryOperator
        }
    }
#endif

extension Lexer.Scanner: Swift.Sendable {}
