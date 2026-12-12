public import Ordinal
public import Text

extension Lexer {

    public struct Position: Equatable, Hashable, Sendable {

        public let offset: Text.Position

        public let location: Text.Location

        @inlinable
        public init(offset: Text.Position, location: Text.Location) {
            self.offset = offset
            self.location = location
        }
    }
}

extension Lexer.Position: CustomStringConvertible {

    @inlinable
    public var description: Swift::String {
        var text = Swift::String()
        text.reserveCapacity(64)
        text += "line "
        text += Swift::String(location.line.underlying)
        text += ", column "
        text += Swift::String(Int(bitPattern: location.column))
        text += " (byte "
        text += Swift::String(Int(bitPattern: offset))
        text += ")"
        return text
    }
}
