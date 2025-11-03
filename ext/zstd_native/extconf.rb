require "mkmf"

# Set the extension name
extension_name = "zstd_native"

# Find zstd library sources
zstd_lib_dir = File.join(__dir__, "zstd/lib")

unless File.directory?(zstd_lib_dir)
  abort "ERROR: zstd library not found. Expected at #{zstd_lib_dir}"
end

# Add include directories
$INCFLAGS << " -I#{zstd_lib_dir}"
$INCFLAGS << " -I#{zstd_lib_dir}/common"

# Find all zstd source files we need
zstd_sources = Dir.glob(File.join(zstd_lib_dir, "common/*.c"))
zstd_sources += Dir.glob(File.join(zstd_lib_dir, "compress/*.c"))
zstd_sources += Dir.glob(File.join(zstd_lib_dir, "decompress/*.c"))
zstd_sources += Dir.glob(File.join(zstd_lib_dir, "dictBuilder/*.c"))

# Add zstd sources to the compilation
$objs = []
zstd_sources.each do |src|
  obj = src.sub(/\.c$/, '.o')
  $objs << obj
end

# Add our extension source
$objs << "zstd_native.o"

# Set optimization flags and disable assembly
$CFLAGS << " -O3 -std=c99 -DZSTD_DISABLE_ASM"

# Create the makefile
create_makefile(extension_name, __dir__)
