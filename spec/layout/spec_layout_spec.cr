require "spec"

describe "spec layout" do
  it "keeps every spec file within line and width limits" do
    violations = [] of String
    Dir.glob("spec/**/*").each do |path|
      next unless File.file?(path)
      lines = File.read(path).lines
      if lines.size >= 37
        violations << "#{path}: #{lines.size} lines"
      end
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
