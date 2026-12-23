require "spec"
require "../../src/alpine"
require "../support/state_directory"

describe Alpine::MKISOConfig do
  it "resolves the host destination and guest copy command" do
    SpecSupport.with_state_directory do |directory|
      source = File.join(directory, "config.yml")
      content = "iso:\n  output_dir: #{directory}\n"
      content += "  filename: test.iso\n"
      File.write(source, content)
      config = Alpine::MKISOConfig.read(source)

      config.host_output_path.should eq(File.join(directory, "test.iso"))
      command = config.guest_copy_command("/mnt/shared/result.iso")
      command.should contain("test.iso")
      command.should contain("cp -f \"$source\"")
      command.should contain("${output_dir#??}")
    end
  end
end
