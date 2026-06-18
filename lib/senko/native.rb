# frozen_string_literal: true

begin
  require 'senko/senko'
rescue LoadError
  begin
    require_relative '../../ext/senko/senko'
  rescue LoadError
    # Pure Ruby fallback. The native extension is a Phase 2 optimization.
  end
end
