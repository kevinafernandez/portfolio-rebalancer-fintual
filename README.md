# Portfolio rebalancer

A pure Ruby solution to [Fintual's portfolio challenge](https://jobs.lever.co/fintual/9c863695-5fdd-40f3-a907-fc8db1227036). Given current holdings and target weights, `Portfolio#rebalance` proposes trades. It leaves the portfolio unchanged.

[Read the development conversation](https://chatgpt.com/s/cx_6b2064d8a5d88191880c6d4af9c08889). I used OpenAI Codex to explore the design, implement the Ruby classes, write tests and refine the documentation.

## How I built the rebalancer

1. **Define what a percentage means.** Ten shares at $500 and twenty-five shares at $200 are each worth $5,000. In a portfolio containing only those holdings, each represents 50% of the invested money.
2. **Separate prices from ownership.** A [Stock](lib/stock.rb) holds a ticker and price. A [Position](lib/position.rb) pairs that stock with a quantity. Two investors can use the same quote and own different amounts.
3. **Represent the target.** A [Portfolio](lib/portfolio.rb) stores target weights in a hash keyed by stock. This keeps the price available even for a stock the investor has yet to buy. A weight of `"0.4"` means 40%.
4. **Compare amounts directly.** Multiplying the portfolio value by each weight gives the target amount. Subtracting the current amount tells us how much to buy or sell without first calculating current percentages.
5. **Return a proposal.** Each trade has a stock, an explicit `:buy` or `:sell` action and a positive quantity. The caller can review the proposal or run it again without changing any holdings.

## Walk through a $10,000 portfolio

Suppose we want 40% META, 50% AAPL and 10% MSFT. We already hold GOOG, which has no target weight. All prices below are illustrative.

**Step 1. Value the holdings.** Multiply each share count by its price. The three current positions add up to $10,000.

**Step 2. Calculate the gaps.** Include every stock that appears in either the holdings or the target. MSFT starts at zero and GOOG has a target of zero.

| Stock | Shares × price | Current value | Weight | Target value | Target − current |
| --- | ---: | ---: | ---: | ---: | ---: |
| META | 10 × $500 | $5,000 | 40% | $4,000 | −$1,000 |
| AAPL | 15 × $200 | $3,000 | 50% | $5,000 | +$2,000 |
| GOOG | 20 × $100 | $2,000 | 0% | $0 | −$2,000 |
| MSFT | 0 × $250 | $0 | 10% | $1,000 | +$1,000 |
| **Total** | | **$10,000** | **100%** | **$10,000** | **$0** |

**Step 3. Convert each gap to shares.** Divide the absolute gap by the price. META is $1,000 above target, so sell 2 shares at $500 each. Selling all 20 GOOG shares releases another $2,000. Together the sales cover 10 AAPL shares and 4 MSFT shares.

## Run it locally

Tested with Ruby 3.2.2 and Bundler 4.0.6. From the repository root, install the dependencies and run the RSpec suite.

```sh
bundle install
bundle exec rspec --format documentation
```

Start `bundle exec irb` in the same directory and paste this example.

```ruby
require "./lib/portfolio"

meta = Stock.new("META", current_price: 500)
aapl = Stock.new("AAPL", current_price: 200)
goog = Stock.new("GOOG", current_price: 100)
msft = Stock.new("MSFT", current_price: 250)

portfolio = Portfolio.new(
  positions: [
    Position.new(meta, quantity: 10),
    Position.new(aapl, quantity: 15),
    Position.new(goog, quantity: 20)
  ],
  allocation: { meta => "0.4", aapl => "0.5", msft => "0.1" }
)

portfolio.rebalance.each do |trade|
  puts [trade[:action], trade[:quantity].to_s("F"), trade[:stock].ticker].join(" ")
end
```

```text
sell 2.0 META
buy 10.0 AAPL
sell 20.0 GOOG
buy 4.0 MSFT
```

### Fractional shares

In the same session, start with one $200 AAPL share and split the portfolio equally between AAPL and META. Moving $100 requires selling half an AAPL share and buying a fifth of a META share.

```ruby
split = Portfolio.new(
  positions: [Position.new(aapl, quantity: 1)],
  allocation: { aapl => "0.5", meta => "0.5" }
)

split.rebalance.each do |trade|
  puts [trade[:action], trade[:quantity].to_s("F"), trade[:stock].ticker].join(" ")
end
```

```text
sell 0.5 AAPL
buy 0.2 META
```

## What the tests cover

- [Stock](spec/stock_spec.rb) normalizes tickers and rejects blank symbols and invalid prices. A new quote for the same ticker still matches the same hash key.
- [Position](spec/position_spec.rb) accepts zero and fractional quantities, preserves sub-cent values and rejects short positions.
- [Portfolio](spec/portfolio_spec.rb) handles new holdings, full exits and repeating decimals. Empty or balanced portfolios return `[]`. Duplicate positions, conflicting prices and weights outside 0–1 or failing to sum to 1 raise `ArgumentError`.

## Scope and precision

Use integers, decimal strings or BigDecimal inputs to avoid carrying floating-point errors into the calculation. Prices must be positive and quantities nonnegative. Fractional shares are allowed. BigDecimal preserves finite decimal inputs and approximates repeating quotients. The proposal applies no broker-specific rounding or minimum trade size. Tiny residual differences between purchases and sales are possible.

All prices stay fixed in one currency. The portfolio is fully invested, with no separate cash balance, deposits, withdrawals, fees or taxes. Trades are proposals only. Their order does not specify execution order.
