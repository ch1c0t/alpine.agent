require "spec"
require "../../src/alpine"
require "../support/state_directory"

describe Alpine::MKISOConfig do
  it "uses UTC time and a run suffix for an omitted filename" do
    SpecSupport.with_state_directory do |directory|
      source = File.join(directory, "source.yml")
      output = File.join(directory, "resolved.yml")
      Dir.mkdir_p(directory)
      File.write(source, "iso:\n  output_dir: /tmp/ISOs\n")
      local = Time.local(
        2026, 12, 24, 3, 10,
        location: Time::Location.fixed(10_800)
      )
      path = Alpine::MKISOConfig.resolve_filename(
        source, output, "20261224T001000-1234-2", local
      )
      path.should eq(output)
      Alpine::MKISOConfig.read(path).filename.should eq(
        "alpine-20261224T001000Z-1234-2.iso"
      )
    end
  end
end
