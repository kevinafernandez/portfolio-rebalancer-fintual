# Portfolio rebalancer

A pure Ruby solution to [Fintual's portfolio challenge](https://jobs.lever.co/fintual/9c863695-5fdd-40f3-a907-fc8db1227036). Given current holdings and target weights, `Portfolio#rebalance` proposes trades. It leaves the portfolio unchanged.

## Run the tests

Tested with Ruby 3.2.2 and Bundler 4.0.6. The only runtime dependency is BigDecimal. Tests use RSpec Core and Expectations.

```sh
bundle install
bundle exec rspec --format documentation
```

## Example

From the repository root, run `bundle exec irb` and paste the following example. Prices are illustrative.

```ruby
require_relative "lib/portfolio"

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

The holdings are worth 10,000. META's target is 4,000, so selling two shares releases 1,000. Exiting GOOG releases another 2,000. Those proceeds cover both purchases.

## Design decisions

- **Stock** captures a price snapshot. Its normalized ticker defines equality and hashing, so independently constructed stocks can identify the same holding. Tickers are unique within this single-market model. A portfolio rejects conflicting prices across holdings and targets.
- **Position** owns the quantity because different investors can hold different amounts of the same stock. Its market value is quantity times price. Supply one position per ticker.
- **Portfolio** indexes positions by stock and keeps targets in a hash. A target needs only a weight and a stock, which also supplies the price for a new holding. Weights must be in [0, 1] and sum to exactly 1.

For each stock in either collection, compute the target value minus the current value. A missing target means a complete exit. A missing position has zero current value. Divide the absolute difference by the price to obtain the quantity. Positive differences imply buys, negative differences imply sales, and zero differences produce no trade. Comparing monetary values directly avoids dividing by the portfolio total, so an empty portfolio returns an empty list.

With hash lookups, expected time and space are linear in the number of holdings and targets.

## Scope and precision

Use integers, decimal strings or BigDecimal inputs to avoid carrying floating-point errors into the calculation. Prices must be positive and quantities nonnegative. Fractional shares are allowed. BigDecimal preserves finite decimal inputs and approximates repeating quotients. The proposal applies no broker-specific rounding or minimum trade size. Tiny residual differences between purchases and sales are possible.

All prices stay fixed in one currency. The portfolio is fully invested, with no separate cash balance, deposits, withdrawals, fees or taxes. Trades are proposals only. Their order does not specify execution order.

## AI assistance

I used OpenAI Codex to discuss the design, implement the classes and write the tests and documentation. The challenge asks applicants to share their AI conversations. The transcript is separate from this repository.
