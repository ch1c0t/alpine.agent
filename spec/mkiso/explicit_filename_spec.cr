require "spec"
require "../../src/alpine"
require "../support/state_directory"

describe Alpine::MKISOConfig do
  it "leaves an explicitly configured ISO filename unchanged" do
    SpecSupport.with_state_directory do |directory|
      source = File.join(directory, "source.yml")
      output = File.join(directory, "resolved.yml")
      Dir.mkdir_p(directory)
      File.write(source, "iso:\n  filename: custom.iso\n")
      path = Alpine::MKISOConfig.resolve_filename(
        source, output, "20261224T001000-1234"
      )
      path.should eq(source)
      File.file?(output).should be_false
      Alpine::MKISOConfig.read(path).filename.should eq("custom.iso")
    end
  end
end
