require "./spec_helper"

describe "source layout" do
  it "keeps source files below the size limits" do
    violations = [] of String
    Dir.glob("src.source/**/*").each do |path|
      next unless File.file?(path)
      lines = File.read(path).lines
      if lines.size >= 37
        violations << "#{path}: #{lines.size} lines"
      end
      lines.each_with_index do |line, index|
        if line.chomp.size >= 75
          violations << "#{path}:#{index + 1}: #{line.chomp.size} chars"
        end
      end
    end
    raise violations.join("\n") unless violations.empty?
  end
end
