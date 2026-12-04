require 'action_view'
require 'pathname'
require 'ripper'
require 'jruby' if defined?(JRUBY_VERSION)

module RailsErbCheck
  require 'rails-erb-check/railtie' if defined?(Rails::Railtie)

  class SyntaxParser < Ripper
    def on_parse_error(message, *)
      raise SyntaxError, "#{filename}:#{lineno}: #{message}"
    end
    alias compile_error on_parse_error
    alias on_alias_error on_parse_error
    alias on_assign_error on_parse_error
    alias on_class_name_error on_parse_error
    alias on_param_error on_parse_error
  end

  # Match Rails' method context so layout yield expressions are valid.
  # None of the backends execute the template.
  def self.syntax_error(source)
    ruby_src = ActionView::Template::Handlers::ERB::Erubi.new(source).src
    wrapped_src = "def __rails_erb_check_template__;#{ruby_src}\nend"
    if defined?(RubyVM::InstructionSequence)
      RubyVM::InstructionSequence.compile(wrapped_src, "(erb)", "(erb)", 1)
    elsif defined?(JRUBY_VERSION)
      JRuby.compile(wrapped_src, "(erb)")
    else
      SyntaxParser.new(wrapped_src, "(erb)", 1).parse
    end
    nil
  rescue SyntaxError => ex
    ex
  end

  def self.valid_syntax?(source)
    syntax_error(source).nil?
  end

  def self.check_files(file_paths)
    success = true

    file_paths.each do |file|
      error = syntax_error(File.read(file))
      next unless error

      relative_path = Pathname.new(File.expand_path(file)).relative_path_from(Rails.root)
      puts "#{relative_path}\e[34m => \e[31minvalid\e[0m"
      puts error

      success = false
    end

    puts "Checked #{file_paths.length} files"

    success
  end
end