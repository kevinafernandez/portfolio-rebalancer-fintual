require_relative "stock"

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
