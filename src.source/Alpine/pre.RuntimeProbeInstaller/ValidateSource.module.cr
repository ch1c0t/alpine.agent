private def validate_source : Nil
  entry = File.join(@checkout_path, "build-alpine-runtime-probe.sh")
  main = File.join(@checkout_path, "src", "main.rs")
  raise "Runtime probe source is incomplete" unless
    File.file?(entry) && File.file?(main)
end
