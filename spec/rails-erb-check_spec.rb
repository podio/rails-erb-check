require File.expand_path(File.dirname(__FILE__) + '/spec_helper')

describe "RailsErbCheck" do
  def erb(name)
    File.open(File.join(File.dirname(__FILE__), 'fixtures', name)).read
  end

  shared_examples "ERB syntax checking" do
    %w(valid1.erb valid2.erb).each do |erb_file|
      it { expect(RailsErbCheck.valid_syntax?(erb(erb_file))).to be true }
    end

    %w(invalid1.erb invalid2.erb).each do |erb_file|
      it { expect(RailsErbCheck.valid_syntax?(erb(erb_file))).to be false }
    end

    it "accepts a layout yielding its body" do
      expect(RailsErbCheck.valid_syntax?("<main><%= yield %></main>")).to be true
    end

    it "accepts a layout yielding named content without executing it" do
      expect(RailsErbCheck.valid_syntax?('<% raise "must not execute" %><%= yield :head %>')).to be true
    end

    it "rejects invalid Ruby in a layout" do
      expect(RailsErbCheck.valid_syntax?("<% if true %><%= yield %>")).to be false
    end

    it "rejects dynamic constant assignment" do
      expect(RailsErbCheck.valid_syntax?("<% CONSTANT = 1 %>")).to be false
    end

    it "reports the original template line for a syntax error" do
      error = RailsErbCheck.syntax_error("<h1>Title</h1>\n<%= ) %>\n")

      expect(error).to be_a(SyntaxError)
      expect(error.message).to match(/\(erb\):2:/)
    end
  end

  context "with the default syntax checker" do
    include_examples "ERB syntax checking"

    it "rejects a break outside a loop" do
      expect(RailsErbCheck.valid_syntax?("<% break %>")).to be false
    end
  end

  context "without a runtime compiler" do
    before do
      hide_const("RubyVM")
      hide_const("JRUBY_VERSION")
    end

    include_examples "ERB syntax checking"

    it "reports invalid files without relying on RubyVM" do
      stub_const("Rails", Module.new)
      allow(Rails).to receive(:root).and_return(Pathname.new(File.expand_path('..', File.dirname(__FILE__))))
      files = %w(valid1.erb invalid1.erb).map do |name|
        File.join(File.dirname(__FILE__), 'fixtures', name)
      end
      result = nil

      expect { result = RailsErbCheck.check_files(files) }.to output(/invalid/).to_stdout
      expect(result).to be false
    end
  end
end
