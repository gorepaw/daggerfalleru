#==============================================================================
# ** Runtime error log (dev)
#------------------------------------------------------------------------------
#  Writes any crash during play to logs/error.log (class, message, backtrace)
#  before RGSS shows its popup, so errors can be read and pasted easily.
#==============================================================================

module SceneManager
  class << self
    alias df_errorlog_run run
    def run
      df_errorlog_run
    rescue SystemExit, RGSSReset
      raise
    rescue Exception => e
      SrcLoader.log_error(e)
      raise
    end
  end
end
