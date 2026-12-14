require_relative "position"

# Compares current holdings with target weights and proposes purchases and
# sales without changing the holdings.
class Portfolio
  def initialize(positions:, allocation:)
    @positions = positions.to_h { |position| [position.stock, position] }
    @allocation = allocation.transform_values { |weight| BigDecimal(weight.to_s) }

    raise ArgumentError, "Duplicate position" if @positions.size != positions.size
    validate_weights!
    validate_prices!
  end

  def total_value
    @positions.values.sum(BigDecimal("0"), &:market_value)
  end

  def rebalance
    value = total_value
    stocks = @positions.keys | @allocation.keys

    stocks.filter_map do |stock|
      target = value * @allocation.fetch(stock, 0)
      current = @positions[stock]&.market_value || 0
      difference = target - current
      next if difference.zero?

      {
        stock: stock,
        action: difference.positive? ? :buy : :sell,
        quantity: difference.abs / stock.current_price
      }
    end
  end

  private

  def validate_weights!
    weights = @allocation.values
    if weights.any? { |weight| !weight.between?(0, 1) }
      raise ArgumentError, "Weights must be between 0 and 1"
    end

    raise ArgumentError, "Weights must sum to 1" if weights.sum != 1
  end

  def validate_prices!
    @allocation.each_key do |stock|
      position = @positions[stock]
      next if position.nil?
      next if position.stock.current_price == stock.current_price

      raise ArgumentError, "Conflicting prices for #{stock.ticker}"
    end
  end
end
