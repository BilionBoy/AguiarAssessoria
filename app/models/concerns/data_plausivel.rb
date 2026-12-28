# frozen_string_literal: true

# Barra datas impossíveis (ano 20000, 0202): só aceita de 1900 a 2100; nascimento e pagamento não ficam no futuro (MAN-01).
module DataPlausivel
  extend ActiveSupport::Concern

  MINIMA = Date.new(1900, 1, 1)
  MAXIMA = Date.new(2100, 12, 31)

  class_methods do
    def data_plausivel(*campos, ate_hoje: false)
      validate do
        campos.each do |campo|
          valor = public_send(campo)
          next if valor.blank?

          data = valor.to_date
          if data < MINIMA || data > MAXIMA
            errors.add(campo, "fora do normal (#{data.strftime('%d/%m/%Y')}): confira o dia, o mês e o ano")
          elsif ate_hoje && data > Date.current
            errors.add(campo, 'não pode ser uma data futura')
          end
        end
      end
    end
  end
end
