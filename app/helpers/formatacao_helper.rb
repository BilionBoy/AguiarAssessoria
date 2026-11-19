# frozen_string_literal: true

module FormatacaoHelper
  def moeda(valor)
    return '-' if valor.nil?

    number_to_currency(valor, unit: 'R$ ', separator: ',', delimiter: '.', format: '%u%n')
  end

  def valor_no_campo(valor)
    valor.nil? ? nil : number_with_precision(valor, precision: 2, separator: ',', delimiter: '.')
  end

  def data_br(data)
    data.present? ? l(data.to_date) : '-'
  end
end
