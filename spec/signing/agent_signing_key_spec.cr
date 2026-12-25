require "spec"
require "../../src/alpine"
require "../support/state_directory"

describe Alpine::AgentSigningKey do
  it "persists its private key with restrictive permissions" do
    SpecSupport.with_state_directory do |directory|
      first = Alpine::AgentSigningKey.new(directory)
      second = Alpine::AgentSigningKey.new(directory)
      key_dir = File.join(directory, "keys")
      private_path = File.join(key_dir, "agent.rsa")
      public_path = File.join(key_dir, "agent.rsa.pub")
      private_mode = File.info(private_path).permissions.to_i & 0o777
      directory_mode = File.info(key_dir).permissions.to_i & 0o777
      private_mode.should eq(0o600)
      directory_mode.should eq(0o700)
      first.fingerprint.should eq(second.fingerprint)
      File.read(private_path).should eq(first.private_key)
      File.read(public_path).should eq(first.public_key)
      first.fingerprint.should match(/\A[0-9a-f]{16}\z/)
    end
  end
end
