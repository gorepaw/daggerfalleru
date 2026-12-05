#==============================================================================
# ** Boot check (dev only)
#------------------------------------------------------------------------------
#  Proves the loader ran: prints to the console (run Game.exe with "console")
#  and writes logs/boot.log with the loaded files and detected Yanfly scripts.
#  Safe to remove from _order.txt once you trust the setup.
#==============================================================================

module DF
  module BootCheck
    def self.run
      lines = []
      lines << "Daggerfalleru boot check #{Time.now}"
      lines << "Loaded #{SrcLoader.loaded.size} src files:"
      SrcLoader.loaded.each { |f| lines << "  #{f}" }
      lines << "Yanfly $imported: #{($imported || {}).keys.sort_by { |k| k.to_s }.join(', ')}"
      Dir.mkdir("logs") unless File.directory?("logs")
      File.open("logs/boot.log", "w") { |f| f.puts(lines) }
      puts lines
    end
  end
end

DF::BootCheck.run
