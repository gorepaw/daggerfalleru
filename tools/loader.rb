#==============================================================================
# ** SrcLoader  (Daggerfalleru)
#------------------------------------------------------------------------------
#  Loads the project's Ruby scripts from plain files in src/, in the order
#  listed in src/_order.txt (one path per line, relative to src/, '#' comments).
#  This keeps custom and vendor code in git-friendly text files.
#
#  The copy that runs lives in the Script Editor under Materials. Its source
#  is tools/loader.rb; reinstall with:
#    python tools/rvscripts.py set SrcLoader tools/loader.rb
#
#  Before an encrypted release, bake src/ into the Script Editor (Phase 8),
#  because encrypted archives don't include src/.
#==============================================================================

module SrcLoader
  DIR   = "src"
  ORDER = "#{DIR}/_order.txt"

  def self.files
    lines = File.open(ORDER, "r:UTF-8") { |f| f.readlines }.map { |l| l.strip }
    lines.reject { |l| l.empty? || l.start_with?("#") }
  end

  def self.run
    @loaded = []
    files.each do |name|
      path = "#{DIR}/#{name}"
      code = File.open(path, "r:UTF-8") { |f| f.read }
      code = code[1..-1] if code[0] == "﻿"   # strip UTF-8 BOM
      eval(code, TOPLEVEL_BINDING, path, 1)
      @loaded << name
    end
  rescue Exception => e
    log_error(e)
    raise
  end

  # Writes logs/error.log so problems can be read without the popup.
  def self.log_error(e)
    Dir.mkdir("logs") unless File.directory?("logs")
    File.open("logs/error.log", "w") do |f|
      f.puts("#{e.class}: #{e.message}")
      f.puts((e.backtrace || []).first(15))
    end
  rescue Exception
  end

  def self.loaded; @loaded || []; end
end

SrcLoader.run if File.exist?(SrcLoader::ORDER)
