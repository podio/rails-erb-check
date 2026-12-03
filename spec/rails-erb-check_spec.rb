require File.expand_path(File.dirname(__FILE__) + '/spec_helper')

describe "RailsErbCheck" do
  def erb(name)
    File.open(File.join(File.dirname(__FILE__), 'fixtures', name)).read
  end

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
end
