import Byte
import Lexer
import Testing
import Text

enum Bracket {}

extension Bracket {
    enum Tokens: Lexer.Pull.Tokens {}
}

extension Bracket.Tokens {
    enum Kind: Equatable, Hashable, Sendable {
        case open
        case close
    }

    enum Error: Swift::Error, Equatable {
        case unexpected(Byte)
        case unbalanced
    }

    static func skip(whitespace scanner: inout Lexer.Scanner) {
        while let byte = scanner.peek() {
            switch byte.underlying {
            case 0x20, 0x09, 0x0A, 0x0D:
                scanner.advance()

            default:
                return
            }
        }
    }

    static func next(
        scanner: inout Lexer.Scanner,
        depth: inout Cardinal,
        limit: Cardinal
    ) throws(Error) -> Kind? {
        skip(whitespace: &scanner)
        guard let byte = scanner.peek() else { return nil }
        switch byte.underlying {
        case 0x5B:
            depth = depth.add.saturating(1)
            if depth > limit { throw .unbalanced }
            scanner.advance()
            return .open

        case 0x5D:
            scanner.advance()
            depth = depth.subtract.saturating(1)
            return .close

        default:
            throw .unexpected(byte)
        }
    }

    static func skip(
        value scanner: inout Lexer.Scanner,
        depth: inout Cardinal,
        limit: Cardinal
    ) throws(Error) {

        let entryDepth = depth
        repeat {
            guard try next(scanner: &scanner, depth: &depth, limit: limit) != nil else {
                throw .unbalanced
            }
        } while depth > entryDepth
    }
}

enum `Lexer.Pull Tests` {}

extension `Lexer.Pull Tests` {
    @Suite
    struct Test {

        private func withSpan<R>(
            _ source: String,
            _ body: (borrowing Swift::Span<Byte>) throws -> R
        ) rethrows -> R {
            let bytes: [Byte] = source.utf8.map(Byte.init(bitPattern:))
            return try bytes.withUnsafeBufferPointer { buffer in
                let span = unsafe Span(_unsafeElements: buffer)
                return try body(span)
            }
        }

        @Test
        func `Empty input yields nil immediately`() throws {
            try withSpan("") { span in
                var stream = Lexer.Pull.Stream<Bracket.Tokens>(span)
                let first = try stream.next()
                #expect(first == nil)
            }
        }

        @Test
        func `Single empty container yields open then close`() throws {
            try withSpan("[]") { span in
                var stream = Lexer.Pull.Stream<Bracket.Tokens>(span)
                let a = try stream.next()
                #expect(a == .open)
                let b = try stream.next()
                #expect(b == .close)
                let c = try stream.next()
                #expect(c == nil)
            }
        }

        @Test
        func `Whitespace is skipped between tokens`() throws {
            try withSpan("  [ \n\t ] ") { span in
                var stream = Lexer.Pull.Stream<Bracket.Tokens>(span)
                let a = try stream.next()
                #expect(a == .open)
                let b = try stream.next()
                #expect(b == .close)
                let c = try stream.next()
                #expect(c == nil)
            }
        }

        @Test
        func `Nested containers update depth correctly`() throws {
            try withSpan("[[[]]]") { span in
                var stream = Lexer.Pull.Stream<Bracket.Tokens>(span)
                for _ in 0..<3 {
                    let kind = try stream.next()
                    #expect(kind == .open)
                }
                for _ in 0..<3 {
                    let kind = try stream.next()
                    #expect(kind == .close)
                }
                let tail = try stream.next()
                #expect(tail == nil)
            }
        }

        @Test
        func `Depth limit is enforced`() throws {
            try withSpan("[[[") { span in
                var stream = Lexer.Pull.Stream<Bracket.Tokens>(span, limit: 2)
                let a = try stream.next()
                #expect(a == .open)
                let b = try stream.next()
                #expect(b == .open)
                #expect(throws: Bracket.Tokens.Error.unbalanced) {
                    try stream.next()
                }
            }
        }

        @Test
        func `peek returns next significant byte without consuming`() throws {
            try withSpan("  [") { span in
                var stream = Lexer.Pull.Stream<Bracket.Tokens>(span)
                #expect(stream.peek()?.underlying == 0x5B)
                #expect(stream.peek()?.underlying == 0x5B)
                let kind = try stream.next()
                #expect(kind == .open)
            }
        }

        @Test
        func `isPristine clears on first next()`() throws {
            try withSpan("[]") { span in
                var stream = Lexer.Pull.Stream<Bracket.Tokens>(span)
                #expect(stream.isPristine == true)
                _ = try stream.next()
                #expect(stream.isPristine == false)
            }
        }

        @Test
        func `position reports current byte offset`() throws {
            try withSpan("  []") { span in
                var stream = Lexer.Pull.Stream<Bracket.Tokens>(span)
                _ = try stream.next()

                #expect(Int(bitPattern: stream.position) == 3)
            }
        }

        @Test
        func `a position in the bytes is given with its line and column`() throws {
            try withSpan("[\n  ]") { span in
                var stream = Lexer.Pull.Stream<Bracket.Tokens>(span)
                _ = try stream.next()
                _ = stream.peek()
                #expect(stream.position(at: stream.position)?.description == "line 2, column 3 (byte 4)")
            }
        }

        @Test
        func `a position past the bytes has no line and column`() {
            withSpan("[]") { span in
                let stream = Lexer.Pull.Stream<Bracket.Tokens>(span)
                #expect(stream.position(at: Text.Position(Ordinal(3))) == nil)
            }
        }

        @Test
        func `touch ends the pristine state and moves nothing`() {
            withSpan("[]") { span in
                var stream = Lexer.Pull.Stream<Bracket.Tokens>(span)
                stream.touch()
                #expect(stream.isPristine == false)
                #expect(Int(bitPattern: stream.position) == 0)
            }
        }

        @Test
        func `a scanner consumes its bytes in order up to the end`() {
            withSpan("[]") { span in
                var scanner = Lexer.Scanner(span)
                #expect(scanner.consume()?.underlying == 0x5B)
                #expect(scanner.consume()?.underlying == 0x5D)
                #expect(scanner.isAtEnd == true)
            }
        }

        @Test
        func `skip on balanced nested container consumes the entire value`() throws {
            try withSpan("[[[]]]") { span in
                var stream = Lexer.Pull.Stream<Bracket.Tokens>(span)
                try stream.skip()
                let tail = try stream.next()
                #expect(tail == nil)
            }
        }
    }
}

extension Bracket {
    enum Count: Lexer.Pull.Assemble.Strategy {}
}

extension Bracket.Count {
    typealias Tokens = Bracket.Tokens
    typealias Value = Int

    static func consume(
        bytes: Swift::Span<Byte>,
        limit: Int
    ) throws(Bracket.Tokens.Error) -> Int {

        var count = 0
        bytes.indices.forEach { i in
            if bytes[i].underlying == 0x5B { count &+= 1 }
        }
        return count
    }

    static func build(
        events: inout Lexer.Pull.Stream<Bracket.Tokens>
    ) throws(Bracket.Tokens.Error) -> Int {

        var count = 0
        while let kind = try events.next() {
            if kind == .open { count &+= 1 }
        }
        return count
    }
}

enum `Lexer.Pull.Assemble Tests` {}

extension `Lexer.Pull.Assemble Tests` {
    @Suite
    struct Test {

        private func withSpan<R>(
            _ source: String,
            _ body: (borrowing Swift::Span<Byte>) throws -> R
        ) rethrows -> R {
            let bytes: [Byte] = source.utf8.map(Byte.init(bitPattern:))
            return try bytes.withUnsafeBufferPointer { buffer in
                let span = unsafe Span(_unsafeElements: buffer)
                return try body(span)
            }
        }

        @Test
        func `FAST path fires when stream is pristine`() throws {
            try withSpan("[[[]]]") { span in
                var stream = Lexer.Pull.Stream<Bracket.Tokens>(span)
                #expect(stream.isPristine == true)
                let count = try Lexer.Pull.Assemble.from(&stream, strategy: Bracket.Count.self)
                #expect(count == 3)
                #expect(stream.isConsumed == true)

                let tail = try stream.next()
                #expect(tail == nil)
            }
        }

        @Test
        func `SLOW path fires when stream is no longer pristine`() throws {
            try withSpan("[[[]]]") { span in
                var stream = Lexer.Pull.Stream<Bracket.Tokens>(span)
                _ = try stream.next()

                let count = try Lexer.Pull.Assemble.from(&stream, strategy: Bracket.Count.self)
                #expect(count == 2)
            }
        }
    }
}
