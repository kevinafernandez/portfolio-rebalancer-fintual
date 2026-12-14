require_relative "../lib/portfolio"

RSpec.describe Portfolio do
  let(:meta) { Stock.new("META", current_price: 500) }
  let(:aapl) { Stock.new("AAPL", current_price: 200) }
  let(:goog) { Stock.new("GOOG", current_price: 100) }
  let(:msft) { Stock.new("MSFT", current_price: 250) }

  it "funds purchases with sales, including a full exit and a new holding" do
    positions = [
      Position.new(meta, quantity: 10),
      Position.new(aapl, quantity: 15),
      Position.new(goog, quantity: 20)
    ]
    portfolio = Portfolio.new(positions: positions, allocation: { meta => "0.4", aapl => "0.5", msft => "0.1" })
    expect(portfolio.total_value).to eq(10_000)
    trades = portfolio.rebalance
    expect(trades).to contain_exactly(
      { stock: meta, action: :sell, quantity: 2 },
      { stock: aapl, action: :buy, quantity: 10 },
      { stock: goog, action: :sell, quantity: 20 },
      { stock: msft, action: :buy, quantity: 4 }
    )
    expect(portfolio.rebalance).to eq(trades)
    expect(portfolio.total_value).to eq(10_000)
  end

  it "preserves decimal quantities and prices" do
    stock = Stock.new("ABC", current_price: "0.1")
    position = Position.new(stock, quantity: "0.3")
    expect(position.market_value).to eql(BigDecimal("0.03"))
    portfolio = Portfolio.new(positions: [position], allocation: { stock => "0.5", aapl => "0.5" })
    expect(portfolio.rebalance).to contain_exactly(
      { stock: stock, action: :sell, quantity: BigDecimal("0.15") },
      { stock: aapl, action: :buy, quantity: BigDecimal("0.000075") }
    )
  end

  it "matches separate instances by ticker and skips balanced holdings" do
    position = Position.new(meta, quantity: 1)
    same_stock = Stock.new("meta", current_price: 500)
    expect(Portfolio.new(positions: [position], allocation: { same_stock => 1 }).rebalance).to be_empty
  end

  it "proposes no trades without capital" do
    expect(Portfolio.new(positions: [], allocation: { meta => 1 }).rebalance).to be_empty
  end

  it "approximates recurring decimals without rounding to whole shares" do
    stock = Stock.new("ABC", current_price: 3)
    portfolio = Portfolio.new(positions: [Position.new(goog, quantity: 1)], allocation: { stock => 1 })
    purchase = portfolio.rebalance.find { |trade| trade[:action] == :buy }
    expect(purchase[:quantity] * 3).to be_within(BigDecimal("1e-20")).of(100)
  end

  it "rejects incomplete or out-of-range weights" do
    [{}, { meta => "0.9" }, { meta => "1.1", goog => "-0.1" }].each do |weights|
      expect { Portfolio.new(positions: [], allocation: weights) }.to raise_error(ArgumentError, /Weights/)
    end
  end

  it "rejects duplicate positions and inconsistent prices" do
    position = Position.new(meta, quantity: 1)
    expect { Portfolio.new(positions: [position, position], allocation: { meta => 1 }) }
      .to raise_error(ArgumentError, /Duplicate/)
    other = Stock.new("META", current_price: 501)
    expect { Portfolio.new(positions: [position], allocation: { other => 1 }) }
      .to raise_error(ArgumentError, /Conflicting/)
  end

  it "rejects invalid prices and short positions" do
    [0, -1, "Infinity", "NaN"].each do |price|
      expect { Stock.new("ABC", current_price: price) }.to raise_error(ArgumentError)
    end
    expect { Position.new(meta, quantity: -1) }.to raise_error(ArgumentError)
  end
end
