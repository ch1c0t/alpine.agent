def rust? : Bool
  target.ends_with?(".rs")
end

def compiler_name : String
  rust? ? "rustc" : "crystal"
end
