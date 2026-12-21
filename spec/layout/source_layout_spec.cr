require "spec"

describe "source layout" do
  it "keeps source files below the size limits" do
    violations = [] of String
    Dir.glob("src.source/**/*").each do |path|
      next unless File.file?(path)
      lines = File.read(path).lines
      violations << "#{path}: #{lines.size} lines" if lines.size >= 37
      lines.each_with_index do |line, index|
        width = line.chomp.size
        if width >= 75
          violations << "#{path}:#{index + 1}: #{width} chars"
        end
      end
    end
    raise violations.join("\n") unless violations.empty?
  end
end
