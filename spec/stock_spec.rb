require_relative "../lib/stock"

RSpec.describe Stock do
  describe ".new" do
    it "normalizes a ticker from an import while preserving the share class" do
      stock = Stock.new(" brk.b ", current_price: "458.37")

      expect(stock.ticker).to eq("BRK.B")
      expect(stock.current_price).to be_a(BigDecimal)
      expect(stock.current_price).to eq(BigDecimal("458.37"))
    end

    it "rejects a blank ticker" do
      expect { Stock.new("  ", current_price: 185) }.to raise_error(ArgumentError, /Ticker/)
    end

    [0, "-0.01", "NaN", "Infinity", nil, "N/A"].each do |price|
      it "rejects a quote of #{price.inspect}" do
        expect { Stock.new("AAPL", current_price: price) }.to raise_error(ArgumentError)
      end
    end
  end

  describe "ticker identity" do
    it "finds the same allocation after a price update" do
      original = Stock.new("AAPL", current_price: "185.40")
      updated = Stock.new("aapl", current_price: "186.10")
      allocation = { original => BigDecimal("0.4") }

      expect(updated).to eq(original)
      expect(allocation.fetch(updated)).to eq(BigDecimal("0.4"))
    end

    it "keeps different share classes distinct even at the same price" do
      voting = Stock.new("GOOGL", current_price: 175)
      nonvoting = Stock.new("GOOG", current_price: 175)

      expect(voting).not_to eq(nonvoting)
      expect([voting, nonvoting].uniq.size).to eq(2)
    end
  end
end
