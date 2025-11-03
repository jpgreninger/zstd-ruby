require "test_helper"

class ZstdNativeTest < Minitest::Test
  def setup
    @test_data = "Hello, World!" * 100
    @small_data = "test"
    @large_data = "x" * 100000
  end

  # Version information tests
  def test_version_number
    version = ZstdNative.version_number
    assert_kind_of Integer, version
    assert version > 0
  end

  def test_version_string
    version = ZstdNative.version_string
    assert_kind_of String, version
    refute_empty version
  end

  # Simple compression/decompression tests
  def test_compress_and_decompress
    compressed = ZstdNative.compress(@test_data)
    assert_kind_of String, compressed
    assert compressed.bytesize < @test_data.bytesize

    decompressed = ZstdNative.decompress(compressed)
    assert_equal @test_data, decompressed
  end

  def test_compress_with_level
    compressed_low = ZstdNative.compress(@test_data, 1)
    compressed_high = ZstdNative.compress(@test_data, 19)

    assert compressed_high.bytesize <= compressed_low.bytesize

    assert_equal @test_data, ZstdNative.decompress(compressed_low)
    assert_equal @test_data, ZstdNative.decompress(compressed_high)
  end

  def test_compress_bound
    bound = ZstdNative.compress_bound(@test_data.bytesize)
    assert_kind_of Integer, bound
    assert bound > 0

    compressed = ZstdNative.compress(@test_data)
    assert compressed.bytesize <= bound
  end

  def test_decompress_invalid_data
    assert_raises(ZstdNative::Error) do
      ZstdNative.decompress("invalid compressed data")
    end
  end

  def test_compress_empty_string
    compressed = ZstdNative.compress("")
    decompressed = ZstdNative.decompress(compressed)
    assert_equal "", decompressed
  end

  def test_large_data_compression
    compressed = ZstdNative.compress(@large_data)
    decompressed = ZstdNative.decompress(compressed)
    assert_equal @large_data, decompressed
  end

  # Frame content size tests
  def test_frame_content_size
    compressed = ZstdNative.compress(@test_data)
    size = ZstdNative.frame_content_size(compressed)
    assert_equal @test_data.bytesize, size
  end

  def test_find_frame_compressed_size
    compressed = ZstdNative.compress(@test_data)
    frame_size = ZstdNative.find_frame_compressed_size(compressed)
    assert_equal compressed.bytesize, frame_size
  end

  # Compression level limits
  def test_min_clevel
    min_level = ZstdNative.min_clevel
    assert_kind_of Integer, min_level
    assert min_level < 0
  end

  def test_max_clevel
    max_level = ZstdNative.max_clevel
    assert_kind_of Integer, max_level
    assert max_level > 0
  end

  def test_default_clevel
    default_level = ZstdNative.default_clevel
    assert_kind_of Integer, default_level
    assert default_level > 0
  end

  # Context-based compression
  def test_cctx_compression
    ctx = ZstdNative::CCtx.new
    compressed = ctx.compress(@test_data, 5)
    decompressed = ZstdNative.decompress(compressed)
    assert_equal @test_data, decompressed
  end

  def test_dctx_decompression
    compressed = ZstdNative.compress(@test_data)
    ctx = ZstdNative::DCtx.new
    decompressed = ctx.decompress(compressed)
    assert_equal @test_data, decompressed
  end

  def test_cctx_reuse
    ctx = ZstdNative::CCtx.new
    compressed1 = ctx.compress(@test_data, 5)
    ctx.reset
    compressed2 = ctx.compress(@small_data, 5)

    assert_equal @test_data, ZstdNative.decompress(compressed1)
    assert_equal @small_data, ZstdNative.decompress(compressed2)
  end

  def test_dctx_reuse
    ctx = ZstdNative::DCtx.new
    compressed1 = ZstdNative.compress(@test_data)
    compressed2 = ZstdNative.compress(@small_data)

    decompressed1 = ctx.decompress(compressed1)
    ctx.reset
    decompressed2 = ctx.decompress(compressed2)

    assert_equal @test_data, decompressed1
    assert_equal @small_data, decompressed2
  end

  # Streaming compression
  def test_cstream_basic
    stream = ZstdNative::CStream.new
    result = stream.compress(@test_data)
    result += stream.finish

    # Use streaming decompression for streaming compressed data
    dstream = ZstdNative::DStream.new
    decompressed = dstream.decompress(result)
    assert_equal @test_data, decompressed
  end

  def test_cstream_multiple_chunks
    stream = ZstdNative::CStream.new(level: 5)
    result = ""
    result += stream.compress("Hello, ")
    result += stream.compress("World!")
    result += stream.finish

    # Use streaming decompression for streaming compressed data
    dstream = ZstdNative::DStream.new
    decompressed = dstream.decompress(result)
    assert_equal "Hello, World!", decompressed
  end

  def test_cstream_flush
    stream = ZstdNative::CStream.new
    result = stream.compress(@test_data)
    result += stream.flush
    result += stream.finish

    # Use streaming decompression for streaming compressed data
    dstream = ZstdNative::DStream.new
    decompressed = dstream.decompress(result)
    assert_equal @test_data, decompressed
  end

  def test_cstream_in_size
    size = ZstdNative::CStream.in_size
    assert_kind_of Integer, size
    assert size > 0
  end

  def test_cstream_out_size
    size = ZstdNative::CStream.out_size
    assert_kind_of Integer, size
    assert size > 0
  end

  # Streaming decompression
  def test_dstream_basic
    compressed = ZstdNative.compress(@test_data)
    stream = ZstdNative::DStream.new
    decompressed = stream.decompress(compressed)

    assert_equal @test_data, decompressed
  end

  def test_dstream_multiple_chunks
    compressed = ZstdNative.compress("Hello, World!")
    stream = ZstdNative::DStream.new

    chunk_size = 10
    result = ""
    offset = 0

    while offset < compressed.bytesize
      chunk = compressed.byteslice(offset, chunk_size)
      result += stream.decompress(chunk)
      offset += chunk_size
    end

    assert_equal "Hello, World!", result
  end

  def test_dstream_in_size
    size = ZstdNative::DStream.in_size
    assert_kind_of Integer, size
    assert size > 0
  end

  def test_dstream_out_size
    size = ZstdNative::DStream.out_size
    assert_kind_of Integer, size
    assert size > 0
  end

  # Dictionary compression
  def test_cdict_compression
    # Create a sample dictionary from similar data
    dict_data = "Hello, World! " * 50
    dict = ZstdNative::CDict.new(dict_data, 5)

    compressed = ZstdNative.compress_using_cdict(@test_data, dict)

    ddict = ZstdNative::DDict.new(dict_data)
    decompressed = ZstdNative.decompress_using_ddict(compressed, ddict)

    assert_equal @test_data, decompressed
  end

  def test_compress_using_dict_raw
    dict_data = "Hello, World! " * 50

    compressed = ZstdNative.compress_using_dict(@test_data, dict_data, 5)
    decompressed = ZstdNative.decompress_using_dict(compressed, dict_data)

    assert_equal @test_data, decompressed
  end

  def test_dict_id_from_dict
    dict_data = "test dictionary data"
    dict = ZstdNative::CDict.new(dict_data)
    dict_id = ZstdNative.dict_id_from_cdict(dict)

    assert_kind_of Integer, dict_id
  end

  def test_dict_id_from_frame
    dict_data = "Hello, World! " * 50
    dict = ZstdNative::CDict.new(dict_data)
    compressed = ZstdNative.compress_using_cdict(@test_data, dict)

    dict_id = ZstdNative.dict_id_from_frame(compressed)
    assert_kind_of Integer, dict_id
  end

  # Context with dictionary
  def test_cctx_with_dictionary
    dict_data = "Hello, World! " * 50

    ctx = ZstdNative::CCtx.new
    ctx.load_dictionary(dict_data)
    compressed = ctx.compress(@test_data, 5)

    dctx = ZstdNative::DCtx.new
    dctx.load_dictionary(dict_data)
    decompressed = dctx.decompress(compressed)

    assert_equal @test_data, decompressed
  end

  def test_cctx_with_cdict
    dict_data = "Hello, World! " * 50
    dict = ZstdNative::CDict.new(dict_data, 5)

    ctx = ZstdNative::CCtx.new
    ctx.ref_cdict(dict)
    compressed = ctx.compress(@test_data, 5)

    ddict = ZstdNative::DDict.new(dict_data)
    dctx = ZstdNative::DCtx.new
    dctx.ref_ddict(ddict)
    decompressed = dctx.decompress(compressed)

    assert_equal @test_data, decompressed
  end

  def test_cctx_with_prefix
    prefix_data = "Hello, World! " * 50

    ctx = ZstdNative::CCtx.new
    ctx.ref_prefix(prefix_data)
    compressed = ctx.compress(@test_data, 5)

    dctx = ZstdNative::DCtx.new
    dctx.ref_prefix(prefix_data)
    decompressed = dctx.decompress(compressed)

    assert_equal @test_data, decompressed
  end

  # Memory size tests
  def test_cctx_size
    ctx = ZstdNative::CCtx.new
    size = ctx.sizeof
    assert_kind_of Integer, size
    assert size > 0
  end

  def test_dctx_size
    ctx = ZstdNative::DCtx.new
    size = ctx.sizeof
    assert_kind_of Integer, size
    assert size > 0
  end

  def test_cdict_size
    dict = ZstdNative::CDict.new("test")
    size = dict.sizeof
    assert_kind_of Integer, size
    assert size > 0
  end

  def test_ddict_size
    dict = ZstdNative::DDict.new("test")
    size = dict.sizeof
    assert_kind_of Integer, size
    assert size > 0
  end
end
