require "bigdecimal"

# Represents a stock at its latest known price. The ticker identifies the stock
# across price updates, including when used as a hash key.
class Stock
  attr_reader :ticker, :current_price

  def initialize(ticker, current_price:)
    @ticker = ticker.strip.upcase.freeze
    @current_price = BigDecimal(current_price.to_s)

    raise ArgumentError, "Ticker is required" if @ticker.empty?
    raise ArgumentError, "Price must be finite and positive" unless valid_price?

    freeze
  end

  def eql?(other)
    other.is_a?(Stock) && ticker == other.ticker
  end
  alias == eql?

  def hash
    ticker.hash
  end

  private

  def valid_price?
    current_price.finite? && current_price.positive?
  end
end
