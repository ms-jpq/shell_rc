#!/usr/bin/env -S -- ruby
# frozen_string_literal: true
# typed: strong

require('bundler')

if $PROGRAM_NAME != __FILE__
  ENV['RUBOCOP_TARGET_RUBY_VERSION'] ||= RuboCop::TargetRuby.supported_versions.max.to_s
  return
end

helix = File.join(ENV.fetch('XDG_CONFIG_HOME'), 'helix')
argv = ['--require', File.join(helix, 'bin', 'rubocop.rb'), *ARGV]
gemfile = Bundler::SharedHelpers.in_bundle?

if gemfile && File.read(gemfile).match?(/rubocop/)
  exec('bundle', 'exec', '--', 'ruby', '-e', "load Gem.bin_path('rubocop', 'rubocop')", '--', *argv)
end

exec(File.join(Dir.home, *%w[.local nix bin rubocop]), *argv)
