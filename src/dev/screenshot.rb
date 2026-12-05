#==============================================================================
# ** Screenshot to PNG (dev only)
#------------------------------------------------------------------------------
#  DF::Shot.save("logs/shot.png")   snaps the screen and writes a PNG.
#  DF::Shot.save_bitmap(bmp, path)  writes any Bitmap.
#  Slow (reads every pixel), so only for tests.
#==============================================================================

module DF
  module Shot
    def self.save(path)
      bmp = Graphics.snap_to_bitmap
      save_bitmap(bmp, path)
    ensure
      bmp.dispose if bmp
    end

    def self.save_bitmap(bmp, path)
      w, h = bmp.width, bmp.height
      raw = ""
      raw.force_encoding("ASCII-8BIT")
      h.times do |y|
        row = [0]
        w.times do |x|
          c = bmp.get_pixel(x, y)
          row << c.red.to_i << c.green.to_i << c.blue.to_i
        end
        raw << row.pack("C*")
      end
      png = "\x89PNG\r\n\x1a\n".force_encoding("ASCII-8BIT")
      png << chunk("IHDR", [w, h, 8, 2, 0, 0, 0].pack("NNCCCCC"))
      png << chunk("IDAT", Zlib::Deflate.deflate(raw))
      png << chunk("IEND", "")
      File.open(path, "wb") { |f| f.write(png) }
      path
    end

    def self.chunk(type, data)
      data = data.dup.force_encoding("ASCII-8BIT")
      [data.bytesize].pack("N") + type + data + [Zlib.crc32(type + data)].pack("N")
    end
  end
end
