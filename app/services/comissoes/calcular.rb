# frozen_string_literal: true

module Comissoes
  # Comissão do corretor = comissão da promotora × % de repasse; arredonda só o valor final (respostas 1 e 3).
  module Calcular
    module_function

    def corretor(comissao_promotora, percentual)
      return nil if comissao_promotora.nil? || percentual.nil?

      (BigDecimal(comissao_promotora.to_s) * BigDecimal(percentual.to_s) / 100).round(2, BigDecimal::ROUND_HALF_UP)
    end

    # Percentual sobre o valor liberado; sem valor liberado positivo não se aplica.
    def taxa(valor, valor_liberado)
      return nil if valor.nil? || valor_liberado.to_d <= 0

      (BigDecimal(valor.to_s) / BigDecimal(valor_liberado.to_s) * 100).round(2, BigDecimal::ROUND_HALF_UP)
    end
  end
end
