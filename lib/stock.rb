require "bigdecimal"

class Stock
  attr_reader :ticker, :current_price

  def initialize(ticker, current_price:)
    @ticker = ticker.strip.upcase.freeze
    @current_price = BigDecimal(current_price.to_s)
    raise ArgumentError, "Ticker is required" if @ticker.empty?
    unless @current_price.finite? && @current_price.positive?
      raise ArgumentError, "Price must be finite and positive"
    end
    freeze
  end

  def eql?(other)
    other.is_a?(Stock) && ticker == other.ticker
  end
  alias == eql?

  def hash
    ticker.hash
  end
end
