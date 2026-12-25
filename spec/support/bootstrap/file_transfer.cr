module SpecSupport
  module FileTransfer
    def write_file(path : String, content : String) : Nil
      @events << "qga.write_file:#{path}:#{content.bytesize}"
    end
  end
end
