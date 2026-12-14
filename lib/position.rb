require_relative "stock"

# Tracks how many shares of a stock a portfolio holds and calculates their
# market value, including fractional shares.
class Position
  attr_reader :stock, :quantity

  def initialize(stock, quantity:)
    @stock = stock
    @quantity = BigDecimal(quantity.to_s)
    unless @quantity.finite? && @quantity >= 0
      raise ArgumentError, "Quantity must be finite and nonnegative"
    end
    freeze
  end

  def market_value
    stock.current_price * quantity
  end
end
