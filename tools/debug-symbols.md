# macOS debug-symbol verification

The package emits DWARF 4 debug information on macOS, including its Swift test
target. This is a compatibility workaround for the Swift 6.2.4 compiler's DWARF 5
name indexes. It retains full debug information and does not disable verification,
filter diagnostics, or change release optimization.

The repeated `warning: input verification failed` messages come from `dsymutil`
after the executable link. Run it with `--verbose --verify-dwarf=input` to see
the underlying errors. In this project they report missing `.debug_names` entries
for integer base types and generic types such as `KeyPath`. Both the bundled
LLVM 17 verifier and LLVM 22.1.4 reproduce the errors, so merely replacing the
symbol-processing tool does not repair the input.

## Small reproduction

Save this as `/tmp/debug-index.swift`:

```swift
struct Item { var value: Int; var title: String }
@inline(never) func read(_ items: [Item], _ key: KeyPath<Item, Int>) -> Int {
    items.reduce(0) { $0 &+ $1[keyPath: key] }
}
print(read([Item(value: 42, title: "test")], \.value))
```

Using Swift 6.2.4:

```sh
swiftc -Osize -g -dwarf-version=5 -c /tmp/debug-index.swift -o /tmp/debug-index5.o
swiftc -Osize -g -dwarf-version=4 -c /tmp/debug-index.swift -o /tmp/debug-index4.o
llvm-dwarfdump --verify /tmp/debug-index5.o
llvm-dwarfdump --verify /tmp/debug-index4.o
```

The first reports a missing `KeyPath` name-index entry; the second reports no
errors. `llvm-dwarfdump` is an investigation tool, not a build dependency.

## Rechecking the workaround

Before removing `debugInfoSettings` from `Package.swift` with a newer compiler,
check both this reproduction and a fresh release app build. Verify the app's
Swift object files and the final dSYM, not just whether the link succeeds:

```sh
llvm-dwarfdump --verify path/to/BoardDrag.swift.o
xcrun dwarfdump --verify path/to/OpenBoard.dSYM
dsymutil --verify-dwarf=all path/to/OpenBoard -o /tmp/OpenBoard-verified.dSYM
```

Keep the app, generated Swift bindings, and test targets on the same debug-info
format. Linux builds are unaffected by the macOS-only setting.

Use the matching toolchain to verify linked dSYMs. Homebrew LLVM 22.1.4 verifies
the corrected input objects, but reports missing `.dwo` files when reading a
dSYM linked by the Swift toolchain's LLVM 17. The Apple verifier and bundled
`dsymutil --verify-dwarf=all` accept that output; LLVM 22 also accepts the same
inputs and verifies its own linked dSYM. This separate cross-version output
check must not be confused with the missing input name-index entries above.
