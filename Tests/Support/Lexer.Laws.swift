public import Byte_Test_Support
public import Cardinal
public import Lexer
import Text

extension Lexer {
    public enum Laws {}
}

extension Lexer.Laws {
    public static func advances<T: Lexer.Pull.Tokens>(_: T.Type, over bytes: [Byte], limit: Cardinal = 512) -> Bool {
        let span = bytes.span
        var scanner = Lexer.Scanner(span)
        var depth: Cardinal = 0
        while true {
            let before = scanner.position
            do throws(T.Error) {
                guard try T.next(scanner: &scanner, depth: &depth, limit: limit) != nil else { return true }
            } catch {
                return true
            }
            guard before < scanner.position else { return false }
        }
    }

    public static func settles<T: Lexer.Pull.Tokens>(_: T.Type, whitespaceOf bytes: [Byte]) -> Bool {
        let span = bytes.span
        var scanner = Lexer.Scanner(span)
        T.skip(whitespace: &scanner)
        let skipped = scanner.position
        T.skip(whitespace: &scanner)
        return scanner.position == skipped
    }

    public static func agrees<S: Lexer.Pull.Assemble.Strategy>(
        _: S.Type,
        on bytes: [Byte],
        limit: Cardinal = 512
    ) -> Bool where S.Value: Equatable, S.Tokens.Error: Equatable {
        let span = bytes.span
        let consumed: Result<S.Value, S.Tokens.Error>
        do throws(S.Tokens.Error) {
            consumed = .success(try S.consume(bytes: span, limit: Int(clamping: limit)))
        } catch {
            consumed = .failure(error)
        }
        var events = Lexer.Pull.Stream<S.Tokens>(span, limit: limit)
        let built: Result<S.Value, S.Tokens.Error>
        do throws(S.Tokens.Error) {
            built = .success(try S.build(events: &events))
        } catch {
            built = .failure(error)
        }
        return consumed == built
    }
}
