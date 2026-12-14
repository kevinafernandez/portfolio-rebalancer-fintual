require_relative "position"

class Portfolio
  def initialize(positions:, allocation:)
    @positions = positions.to_h { |position| [position.stock, position] }
    @allocation = allocation.transform_values { |weight| BigDecimal(weight.to_s) }

    raise ArgumentError, "Duplicate position" if @positions.size != positions.size
    unless @allocation.values.all? { |weight| weight.between?(0, 1) } && @allocation.values.sum == 1
      raise ArgumentError, "Weights must be between 0 and 1 and sum to 1"
    end

    @allocation.each_key do |stock|
      position = @positions[stock]
      if position && position.stock.current_price != stock.current_price
        raise ArgumentError, "Conflicting prices for #{stock.ticker}"
      end
    end
  end

  def total_value
    @positions.values.sum(BigDecimal("0"), &:market_value)
  end

  def rebalance
    value = total_value

    # Include both exits (no target) and entries (no current position).
    (@positions.keys | @allocation.keys).filter_map do |stock|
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
end
