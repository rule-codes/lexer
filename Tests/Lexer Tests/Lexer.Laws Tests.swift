import Byte
import Lexer
import Lexer_Test_Support
import Testing

@Suite struct `Lexer.Laws Tests` {
    private static let sources = ["", "  ", "[[[]]]", " [ [] ]\n", "[x", "]"]

    @Test(arguments: sources)
    func `every token moves the scanner on, and whitespace is skipped once`(source: String) {
        let bytes = [Byte](utf8: source)
        #expect(Lexer.Laws.advances(Bracket.Tokens.self, over: bytes))
        #expect(Lexer.Laws.settles(Bracket.Tokens.self, whitespaceOf: bytes))
    }

    @Test(arguments: ["", "[[[]]]", " [ [] ]\n"])
    func `a strategy reads the same value from the bytes and from the tokens`(source: String) {
        #expect(Lexer.Laws.agrees(Bracket.Count.self, on: [Byte](utf8: source)))
    }
}
