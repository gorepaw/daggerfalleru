#==============================================================================
# ** Shared window helpers  (Daggerfalleru)
#==============================================================================
module DF
  # Mixed into Window_Base: word wrap for the current font.
  module WindowText
    def df_wrap(text, width)
      lines = []
      text.to_s.split("\n").each do |para|
        cur = ""
        para.split(" ").each do |w|
          try = cur.empty? ? w : "#{cur} #{w}"
          if !cur.empty? && text_size(try).width > width
            lines << cur
            cur = w
          else
            cur = try
          end
        end
        lines << cur
      end
      lines
    end

    # Draws wrapped text from y; returns the y below it.
    def df_draw_wrapped(x, y, width, text, lh = line_height)
      df_wrap(text, width).each { |l| draw_text(x, y, width, lh, l); y += lh }
      y
    end
  end
end

class Window_Base
  include DF::WindowText
end
