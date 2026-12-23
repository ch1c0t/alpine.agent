def guest_copy_command(destination : String) : String
  [
    "output_dir=#{shell_quote(@output_dir)}",
    "case \"$output_dir\" in",
    "  '~') output_dir=\"$HOME\" ;;",
    "  '~/'*) output_dir=\"$HOME/${output_dir#??}\" ;;",
    "  /*) ;;",
    "  *) output_dir=\"$PWD/$output_dir\" ;;",
    "esac",
    "source=\"$output_dir/#{@filename}\"",
    "test -s \"$source\"",
    "cp -f \"$source\" #{shell_quote(destination)}",
  ].join("\n")
end

private def shell_quote(value : String) : String
  "'" + value.gsub("'", "'\\''") + "'"
end
