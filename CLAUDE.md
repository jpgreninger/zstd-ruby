# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

zstd-native-ruby is a Ruby gem that provides comprehensive native bindings to the Facebook Zstandard (zstd) compression library. The gem bundles zstd v1.5.7 source code and compiles it as a native Ruby extension.

## Build Commands

### Building the Extension
```bash
# Clean and rebuild the C extension
cd ext/zstd_native && make clean && ruby extconf.rb && make
cp zstd_native.so ../../lib/zstd_native/
cd ../..

# Or use rake (after initial setup)
rake compile
```

### Running Tests
```bash
# Run all tests
ruby -Ilib -Itest test/zstd_native_test.rb

# Or use rake
rake test
```

### Building the Gem
```bash
# Build gem package
gem build zstd-native-ruby.gemspec

# Verify gem contents
gem spec zstd-native-ruby-1.0.2.gem
```

### Installing Locally
```bash
gem install zstd-native-ruby-1.0.2.gem
```

## Architecture

### Directory Structure
```
/
├── ext/zstd_native/           # C extension code
│   ├── zstd_native.c          # Ruby bindings implementation
│   ├── extconf.rb             # Build configuration
│   └── zstd/                  # Bundled zstd 1.5.7 source
│       └── lib/               # zstd library source files
├── lib/
│   ├── zstd_native.rb         # Ruby module loader
│   └── zstd_native/
│       ├── version.rb         # Gem version
│       └── zstd_native.so     # Compiled extension
└── test/
    ├── test_helper.rb
    └── zstd_native_test.rb    # Comprehensive test suite
```

### Ruby API Design

The gem provides several layers of abstraction:

**Module Methods** (`ZstdNative.*`):
- Simple compression/decompression: `compress()`, `decompress()`
- Utilities: `version_string()`, `compress_bound()`, `frame_content_size()`
- Compression level info: `min_clevel()`, `max_clevel()`, `default_clevel()`
- Dictionary helpers: `compress_using_dict()`, `decompress_using_dict()`

**Context Classes** (reusable compression/decompression contexts):
- `ZstdNative::CCtx` - Compression context with dictionary support
- `ZstdNative::DCtx` - Decompression context with dictionary support

**Streaming Classes** (for processing data in chunks):
- `ZstdNative::CStream` - Streaming compression
- `ZstdNative::DStream` - Streaming decompression

**Dictionary Classes** (for optimized compression of similar data):
- `ZstdNative::CDict` - Pre-parsed compression dictionary
- `ZstdNative::DDict` - Pre-parsed decompression dictionary

### C Extension Architecture

**ext/zstd_native/zstd_native.c** is the main binding file:

1. **Type System**: Uses Ruby's `TypedData` API with forward-declared `rb_data_type_t` structures for type safety
2. **Memory Management**: Automatic cleanup via Ruby GC with custom free functions
3. **Error Handling**: `check_zstd_error()` helper converts zstd errors to Ruby exceptions
4. **Data Types**: All C structures are wrapped in Ruby objects with proper allocation/deallocation

**Streaming Implementation**:
- Streaming compressed data does not include content size by default
- Tests use `DStream` for decompressing streaming output (not simple `decompress()`)
- Proper buffer management with dynamic resizing for output

**Dictionary Implementation**:
- Both "raw" dictionary (from strings) and pre-parsed dictionaries (CDict/DDict) supported
- Context-based API allows attaching dictionaries to reusable contexts
- Prefix-based compression supported via `ref_prefix()`

### Build Configuration

**extconf.rb** handles:
- Location of bundled zstd source (`ext/zstd_native/zstd/lib`)
- Compilation of all required zstd source files (common, compress, decompress, dictBuilder)
- Disables assembly optimizations (`-DZSTD_DISABLE_ASM`) for portability
- Sets C99 standard and O3 optimization

### Test Strategy

The test suite uses Minitest and covers:
- All public API functions
- Edge cases (empty data, invalid data, large data)
- Context reuse patterns
- Streaming with multiple chunks
- Dictionary compression/decompression
- Error conditions

Tests follow TDD principles - they were written before the implementation.

## Development Workflow

### Making Changes to the C Extension

1. Edit `ext/zstd_native/zstd_native.c`
2. Rebuild: `cd ext/zstd_native && make clean && make`
3. Copy SO: `cp ext/zstd_native/zstd_native.so lib/zstd_native/`
4. Run tests: `ruby -Ilib -Itest test/zstd_native_test.rb`

### Adding New API Functions

1. Add Ruby method definition to `Init_zstd_native()` function
2. Implement C function following existing patterns
3. Add test coverage in `test/zstd_native_test.rb`
4. Update README.md with usage examples

### Type Safety Notes

- All C type structures must be forward-declared at the top of the file
- Use correct type structure in `TypedData_Get_Struct()` calls
- Example: `TypedData_Get_Struct(cdict_val, ZSTD_CDict, &cdict_type, cdict)`

## Gem Publishing

The gem is configured for publishing to RubyGems.org:
- Gemspec includes all metadata (author, license, homepage)
- Gemspec properly lists extension build requirements
- Source code bundle includes zstd library
- Version is 1.0.2

To publish:
```bash
gem build zstd-native-ruby.gemspec
gem push zstd-native-ruby-1.0.2.gem
```

## Important Notes

- The bundled zstd source is v1.5.7
- Assembly optimizations are disabled for cross-platform compatibility
- Streaming compression requires streaming decompression (or vice versa)
- Dictionary IDs can be extracted from compressed frames
- All tests must pass before releasing
