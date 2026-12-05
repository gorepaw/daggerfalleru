#==============================================================================
# ** Data tool (dev only)
#------------------------------------------------------------------------------
#  Runs a Ruby script inside the game so it can read and write Data/*.rvdata2
#  with the real RPG:: classes (load_data / save_data). Does nothing unless
#  logs/datatool.flag exists; the flag's first line is the script path.
#  The RPG Maker editor must be closed.
#
#    bash tools/datatool.sh tools/data/dump_classes.rb
#
#  Scripts write output with DF::DataTool.log("...") -> logs/datatool.log.
#==============================================================================

module DF
  module DataTool
    FLAG = "logs/datatool.flag"
    LOG  = "logs/datatool.log"

    def self.enabled?; File.exist?(FLAG); end
    def self.log(line); File.open(LOG, "a:UTF-8") { |f| f.puts(line) }; end

    def self.run
      script = File.read(FLAG).strip
      File.open(LOG, "w:UTF-8") { |f| f.puts("datatool: #{script}") }
      code = File.open(script, "r:UTF-8") { |f| f.read }
      eval(code, TOPLEVEL_BINDING, script, 1)
      log("DATATOOL OK")
    rescue Exception => e
      log("DATATOOL ERROR #{e.class}: #{e.message}")
      (e.backtrace || []).first(10).each { |l| log("  #{l}") }
    end
  end
end

if DF::DataTool.enabled?
  class Scene_DataTool < Scene_Base
    def start
      super
      DF::DataTool.run
      SceneManager.exit
    end
  end

  module SceneManager
    def self.first_scene_class; Scene_DataTool; end
  end
end
