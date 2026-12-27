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
        do throws(Text.Location.Tracker.Error) {
            return try tracker.location(at: position)
        } catch {
            preconditionFailure()
        }
    }

    @inlinable
    public func location(at position: Text.Position) -> Text.Location {
        guard let end = Int(exactly: position), end <= source.count else {
            preconditionFailure()
        }
        var tracker = Text.Location.Tracker()
        do throws(Text.Location.Tracker.Error) {
            var index = 0
            while index < end {
                let byte = source[index]
                let isLineFeed = byte == .ascii.lf
                let isLoneCarriageReturn =
                    byte == .ascii.cr && !(index + 1 < source.count && source[index + 1] == .ascii.lf)
                if isLineFeed || isLoneCarriageReturn {
                    try tracker.newline(at: Text.Position(_unchecked: Ordinal(UInt(index))))
                }
                index += 1
            }
            return try tracker.location(at: position)
        } catch {
            preconditionFailure()
        }
    }

    @inlinable
    public var isAtEnd: Bool { offset == source.count }

    @inlinable
    public func peek() -> Byte? { isAtEnd ? nil : source[offset] }

    @inlinable
    public func peek(at distance: Text.Count) -> Byte? {
        guard let distance = Int(exactly: distance),
            distance < source.count - offset
        else { return nil }
        return source[offset + distance]
    }

    @inlinable
    @_lifetime(self: copy self)
    public mutating func advance() {
        precondition(offset < source.count)
        offset += 1
    }

    @inlinable
    @_lifetime(self: copy self)
    public mutating func consume() -> Byte {
        precondition(offset < source.count)
        let byte = source[offset]
        offset += 1
        return byte
    }

    @inlinable
    @_lifetime(self: copy self)
    public mutating func newline(at position: Text.Position) {
        do throws(Text.Location.Tracker.Error) {
            try tracker.newline(at: position)
        } catch {
            preconditionFailure()
        }
    }
}

extension Lexer.Scanner {
    @usableFromInline
    internal var cursor: Text.Position {
        @inlinable

        get { position }
        @inlinable
        @_lifetime(self: copy self)
        set {
            guard let value = Int(exactly: newValue), value <= source.count else {
                preconditionFailure()
            }
            offset = value
        }
    }
}

extension Lexer.Scanner {

    @inlinable
    @inline(__always)
    package func contains(_ position: Text.Position) -> Bool {
        guard let index = Int(exactly: position) else { return false }
        return index < source.count
    }

    @inlinable
    @inline(__always)
    package func byte(at position: Text.Position) -> Byte {
        guard let index = Int(exactly: position), index < source.count else {
            preconditionFailure()
        }
        return source[index]
    }

    @inlinable
    @inline(__always)
    @_lifetime(borrow self)
    public func extract(
        from start: Text.Position,
        to end: Text.Position
    ) -> Swift::Span<Byte> {
        guard let lower = Int(exactly: start),
            let upper = Int(exactly: end),
            lower <= upper, upper <= source.count
        else {
            preconditionFailure()
        }
        return source.extracting(lower..<upper)
    }

    @inlinable
    @inline(__always)
    package func range(
        from start: Text.Position,
        to end: Text.Position
    ) -> Text.Range {
        do throws(Text.Range.Error) {
            return try Text.Range(start: start, end: end)
        } catch {
            preconditionFailure()
        }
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

            let leadingStart = cursor
            leading(diagnostics: &diagnostics)
            let leadingLength = distance(from: leadingStart, to: cursor)

            guard contains(cursor) else {
                hasEmittedEndOfFile = true
                return Lexer.Lexeme(
                    kind: .endOfFile,
                    range: range(from: cursor, to: cursor),
                    trivia: Lexer.Lexeme.Trivia(leading: leadingLength, trailing: .zero)
                )
            }

            let tokenStart = cursor
            let kind = token(diagnostics: &diagnostics)
            let tokenEnd = cursor

            let trailingStart = cursor
            trailing()
            let trailingLength = distance(from: trailingStart, to: cursor)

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
        while contains(cursor) {
            let b = byte(at: cursor)
            switch b {
            case .ascii.space, .ascii.tab, .ascii.vtab, .ascii.ff:
                advance()

            case .ascii.cr:
                if peek(at: .one) == .ascii.lf {
                    advance()
                }
                newline(at: cursor)
                advance()

            case .ascii.lf:
                newline(at: cursor)
                advance()

            case .ascii.slash:
                if peek(at: .one) == .ascii.slash {

                    advance()
                    advance()
                    while contains(cursor) {
                        let c = byte(at: cursor)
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
        while contains(cursor) {
            let b = byte(at: cursor)
            guard b == .ascii.space || b == .ascii.tab else { return }
            advance()
        }
    }

    @inlinable
    @_lifetime(self: copy self)
    package mutating func comment(
        diagnostics: inout [Lexer.Error]
    ) {
        let start = cursor
        advance()
        advance()
        var depth = 1

        while contains(cursor) && depth > 0 {
            let b = byte(at: cursor)
            if b == .ascii.slash && peek(at: .one) == .ascii.asterisk {
                advance()
                advance()
                depth += 1
            } else if b == .ascii.asterisk && peek(at: .one) == .ascii.slash {
                advance()
                advance()
                depth -= 1
            } else if b == .ascii.cr {
                if peek(at: .one) == .ascii.lf {
                    advance()
                }
                newline(at: cursor)
                advance()
            } else if b == .ascii.lf {
                newline(at: cursor)
                advance()
            } else {
                advance()
            }
        }

        if depth > 0 {
            diagnostics.append(.unterminatedBlockComment(at: start))
        }
    }
}

#if Token
    extension Lexer.Scanner {

        @inlinable
        @_lifetime(self: copy self)
        package mutating func token(
            diagnostics: inout [Lexer.Error]
        ) -> Token.Kind {
            let b = byte(at: cursor)

            if Lexer.Classify.isIdentifierStart(b) {
                return identifier()
            }
            if b == .ascii.dollarSign {
                return dollar()
            }
            if Lexer.Classify.isDecimalDigit(b) {
                return number(diagnostics: &diagnostics)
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
                diagnostics.append(.invalidCharacter(at: cursor))
                advance()
                return .unknown
            }
        }
    }

    extension Lexer.Scanner {

        @inlinable
        @_lifetime(self: copy self)
        package mutating func identifier() -> Token.Kind {
            let start = cursor
            advance()

            while contains(cursor)
                && Lexer.Classify.isIdentifierContinuation(byte(at: cursor))
            {
                advance()
            }

            if start.successor.saturating() == cursor && byte(at: start) == .ascii.underline {
                return .wildcard
            }

            let keyword = Token.Keyword(extract(from: start, to: cursor))

            if let keyword {
                return .keyword(keyword)
            }

            return .identifier
        }

        @inlinable
        @_lifetime(self: copy self)
        package mutating func dollar() -> Token.Kind {
            advance()
            while contains(cursor)
                && Lexer.Classify.isDecimalDigit(byte(at: cursor))
            {
                advance()
            }
            return .dollarIdentifier
        }

        @inlinable
        @_lifetime(self: copy self)
        package mutating func number(
            diagnostics: inout [Lexer.Error]
        ) -> Token.Kind {
            var isFloat = false
            let first = byte(at: cursor)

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

            if contains(cursor) && byte(at: cursor) == .ascii.period {
                if let d = peek(at: .one), Lexer.Classify.isDecimalDigit(d) {
                    advance()
                    digits(Lexer.Classify.isDecimalDigit)
                    isFloat = true
                }
            }

            if contains(cursor) {
                let b = byte(at: cursor)
                if b == .ascii.e || b == .ascii.E {
                    advance()
                    if contains(cursor) {
                        let s = byte(at: cursor)
                        if s == .ascii.plus || s == .ascii.hyphen { advance() }
                    }
                    digits(Lexer.Classify.isDecimalDigit)
                    isFloat = true
                }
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
            guard contains(cursor) && predicate(byte(at: cursor)) else {
                diagnostics.append(.expectedDigitAfterPrefix(at: cursor))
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
            while contains(cursor) && predicate(byte(at: cursor)) {
                advance()
            }
            while contains(cursor) && byte(at: cursor) == .ascii.underline {
                advance()
                while contains(cursor) && predicate(byte(at: cursor)) {
                    advance()
                }
            }
        }

        @inlinable
        @_lifetime(self: copy self)
        package mutating func directive() -> Token.Kind {
            let after = cursor.successor.saturating()

            var end = after
            while contains(end) && Lexer.Classify.isIdentifierContinuation(byte(at: end)) {
                end = end.successor.saturating()
            }

            let kind: Token.Kind? = extract(from: after, to: end)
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

            if let kind {
                cursor = end
                return kind
            }

            cursor = after
            return .pound
        }

        @inlinable
        @_lifetime(self: copy self)
        package mutating func string(
            diagnostics: inout [Lexer.Error]
        ) -> Token.Kind {
            let start = cursor
            advance()

            while contains(cursor) {
                let b = byte(at: cursor)
                switch b {
                case .ascii.quotationMark:
                    advance()
                    return .stringLiteral

                case .ascii.backslash:
                    let escape = cursor
                    advance()
                    guard contains(cursor) else { break }
                    switch byte(at: cursor) {
                    case .ascii.`0`, .ascii.backslash, .ascii.t, .ascii.n, .ascii.r,
                        .ascii.quotationMark, .ascii.apostrophe, .ascii.leftParenthesis:
                        advance()

                    case .ascii.u where peek(at: .one) == .ascii.leftBrace:
                        advance()

                    case .ascii.lf, .ascii.cr:
                        diagnostics.append(.invalidEscapeSequence(at: escape))

                    default:
                        diagnostics.append(.invalidEscapeSequence(at: escape))
                        advance()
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
            while contains(cursor)
                && Lexer.Classify.isOperatorContinuation(byte(at: cursor))
            {
                advance()
            }
            return .binaryOperator
        }
    }
#endif

extension Lexer.Scanner: Swift.Sendable {}
