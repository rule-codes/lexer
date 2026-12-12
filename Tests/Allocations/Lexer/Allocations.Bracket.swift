#if (os(macOS) || os(Linux)) && !DEBUG
    import Byte
    import Lexer

    extension Allocations {
        enum Bracket: Lexer.Pull.Tokens {}
    }

    extension Allocations.Bracket {
        enum Kind: Equatable, Hashable, Sendable {
            case open
            case close
        }

        enum Error: Swift.Error, Equatable {
            case unexpected(Byte)
            case unbalanced
        }

        static func delta(for kind: Kind) -> Int {
            switch kind {
            case .open: return 1
            case .close: return -1
            }
        }

        static func skip(whitespace scanner: inout Lexer.Scanner) {
            while let byte = scanner.peek(), byte.underlying == 0x20 {
                scanner.advance()
            }
        }

        static func next(scanner: inout Lexer.Scanner, depth: inout Int, limit: Int) throws(Error) -> Kind? {
            skip(whitespace: &scanner)
            guard let byte = scanner.peek() else { return nil }
            switch byte.underlying {
            case 0x5B:
                depth &+= 1
                if depth > limit { throw .unbalanced }
                scanner.advance()
                return .open

            case 0x5D:
                scanner.advance()
                depth &-= 1
                return .close

            default:
                throw .unexpected(byte)
            }
        }

        static func skip(value scanner: inout Lexer.Scanner, depth: inout Int, limit: Int) throws(Error) {
            let entry = depth
            repeat {
                guard try next(scanner: &scanner, depth: &depth, limit: limit) != nil else { throw .unbalanced }
            } while depth > entry
        }
    }

    extension Allocations.Bracket {
        enum Count: Lexer.Pull.Assemble.Strategy {
            typealias Tokens = Allocations.Bracket

            static func consume(bytes: Span<Byte>, limit: Int) throws(Allocations.Bracket.Error) -> Int {
                bytes.count
            }

            static func build(events: inout Lexer.Pull.Stream<Allocations.Bracket>) throws(Allocations.Bracket.Error) -> Int {
                var count = 0
                while try events.next() != nil { count += 1 }
                return count
            }
        }
    }
#endif
