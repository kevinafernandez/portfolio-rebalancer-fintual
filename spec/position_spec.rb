require_relative "../lib/position"

RSpec.describe Position do
  let(:stock) { Stock.new("AAPL", current_price: "189.95") }

  describe "#market_value" do
    it "values independent holdings of the same stock" do
      first = Position.new(stock, quantity: 2)
      second = Position.new(stock, quantity: 10)

      expect(first.market_value).to eq(BigDecimal("379.90"))
      expect(second.market_value).to eq(BigDecimal("1899.50"))
    end

    it "preserves sub-cent precision for fractional shares" do
      position = Position.new(stock, quantity: "0.125")

      expect(position.quantity).to be_a(BigDecimal)
      expect(position.market_value).to be_a(BigDecimal)
      expect(position.market_value).to eq(BigDecimal("23.74375"))
    end

    it "values a fully sold position at zero" do
      expect(Position.new(stock, quantity: 0).market_value).to eq(0)
    end
  end

  describe ".new" do
    [-1, "-0.000001", "NaN", "Infinity", nil, "N/A"].each do |quantity|
      it "rejects a share count of #{quantity.inspect}" do
        expect { Position.new(stock, quantity: quantity) }.to raise_error(ArgumentError)
      end
    end
  end
end
