require "spec"
require "../../src/alpine"
require "../support/bootstrap"

describe Alpine::Agent::Bootstrap::GuestProvisioner do
  it "builds and installs static cmdd after setting the font" do
    SpecSupport.with_state_directory do |directory|
      events = [] of String
      agent = SpecSupport::GuestAgent.new(events)
      run = Alpine::Run.new(directory)
      provisioner = Alpine::Agent::Bootstrap::GuestProvisioner.new(
        agent, run, nil
      )
      provisioner.run
      events[0].should contain("modprobe 9pnet_virtio")
      events[1].should contain("apk add font-terminus kbd")
      events[2].should contain("setfont")
      script = events[3]
      script.should contain(
        "git clone " + Alpine::CMDD::SOURCE_REPOSITORY
      )
      script.should contain(
        "git checkout --detach " + Alpine::CMDD::SOURCE_REVISION
      )
      script.should contain("--release --static")
      script.should contain("binutils")
      script.should contain("gc-static")
      script.should contain("pcre2-static")
      script.should contain("yaml-static")
      script.should contain("readelf -l bin/cmdd")
      script.should contain("readelf -d bin/cmdd")
      script.should contain("/usr/local/bin/cmdd")
    end
  end
end
