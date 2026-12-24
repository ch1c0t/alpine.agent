
private def current_revision : String
  content = String.build do |buffer|
    source_files.each do |path|
      buffer << path.sub("#{@checkout_path}/", "") << '\0'
      buffer << File.read(path) << '\0'
    end
  end
  Digest::SHA256.hexdigest(content)[0, 40]
end
