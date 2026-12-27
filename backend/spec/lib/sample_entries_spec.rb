require "rails_helper"

RSpec.describe SampleEntries do
  before { load Rails.root.join("db/seeds.rb") }

  it "当月を含む直近 6 か月分の明細を投入する" do
    count = described_class.new(Date.new(2026, 12, 28)).replace_all

    expect(count).to eq(72)
    expect(Entry.count).to eq(72)
    expect(Entry.minimum(:occurred_on)).to eq(Date.new(2026, 7, 3))
    expect(Entry.maximum(:occurred_on)).to eq(Date.new(2026, 12, 28))
  end

  it "何回実行しても件数は増えない" do
    2.times { described_class.new(Date.new(2026, 12, 28)).replace_all }

    expect(Entry.count).to eq(72)
  end

  it "月末より後の日付は月末に寄せる" do
    described_class.new(Date.new(2027, 2, 10)).replace_all

    expect(Entry.in_month(Date.new(2027, 2, 1)).maximum(:occurred_on)).to eq(Date.new(2027, 2, 28))
  end
end
