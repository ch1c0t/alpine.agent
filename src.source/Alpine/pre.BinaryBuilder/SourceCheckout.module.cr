private def source_checkout : String
  if path = @binary.source_path
    "cp -R '#{path}/.' '#{@work}'"
  else
    [
      "git init '#{@work}' >/dev/null 2>&1",
      "git -C '#{@work}' fetch --depth 1 " +
        "'#{@binary.repository}' '#{@binary.revision}'",
      "git -C '#{@work}' checkout --detach FETCH_HEAD",
    ].join(" && ")
  end
end
